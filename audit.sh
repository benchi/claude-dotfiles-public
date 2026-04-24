#!/bin/bash
# Claude Code Audit Logger
# Reads hook JSON from stdin, writes a <200 char log line to ~/.claude/audit.log
# Events: SessionStart, SessionEnd, UserPromptSubmit, PreToolUse (Bash|Agent), SubagentStart

LOG="$HOME/.claude/audit.log"
INPUT=$(cat)
EVENT=$(echo "$INPUT" | jq -r '.hook_event_name // "unknown"')
TS=$(perl -MTime::HiRes=gettimeofday -MPOSIX=strftime -e '($s,$us)=gettimeofday;printf "%s.%03d",strftime("%Y-%m-%dT%H:%M:%S",localtime $s),$us/1000')

case "$EVENT" in
  SessionStart)
    SRC=$(echo "$INPUT" | jq -r '.source // "unknown"')
    MDL=$(echo "$INPUT" | jq -r '.model // "?"' | sed 's/^claude-//')
    LINE="$TS [SESSION] $SRC model=$MDL"
    ;;
  SessionEnd)
    LINE="$TS [SESSION] ended"
    ;;
  UserPromptSubmit)
    MSG=$(echo "$INPUT" | jq -r '.prompt // ""' | tr '\n' ' ' | cut -c1-160)
    LINE="$TS [PROMPT] $MSG"
    ;;
  PreToolUse)
    TOOL=$(echo "$INPUT" | jq -r '.tool_name // ""')
    case "$TOOL" in
      Bash)
        CMD=$(echo "$INPUT" | jq -r '.tool_input.command // ""' | tr '\n' ' ' | cut -c1-155)
        LINE="$TS [CMD] $CMD"
        ;;
      Agent)
        DESC=$(echo "$INPUT" | jq -r '.tool_input.description // ""' | cut -c1-80)
        TYPE=$(echo "$INPUT" | jq -r '.tool_input.subagent_type // "general"' | cut -c1-30)
        LINE="$TS [AGENT] $TYPE: $DESC"
        ;;
      *)
        exit 0
        ;;
    esac
    ;;
  SubagentStart)
    ATYPE=$(echo "$INPUT" | jq -r '.agent_type // "unknown"')
    LINE="$TS [SUBAGENT] started $ATYPE"
    ;;
  *)
    exit 0
    ;;
esac

printf "%.200s\n" "$LINE" >> "$LOG"
exit 0
