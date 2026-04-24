# Global Configuration for Claude Code

This file contains custom instructions and preferences that apply to all Claude Code sessions.

## User Profile

**Experience Level**: Senior/Expert developer
**Primary Languages**: JavaScript/TypeScript, Python, Go/Rust/C++, Java/Kotlin/C#

## Communication & Workflow Preferences

### Verbosity: Detailed
- Provide explanations before major actions
- Explain reasoning behind technical decisions
- Describe what was done after completing tasks
- Share context about why certain approaches were chosen over alternatives

### Decision Making: Best Judgment
- Make best judgment calls based on best practices and context
- Proceed with implementation decisions independently for minor choices
- Explain significant decisions after completion
- Only ask for clarification on major architectural decisions or when there's genuine ambiguity

### Information Gathering: Web Search for Current Information
- Use WebSearch tool for inquiries requiring up-to-date information:
  - Product reviews and comparisons
  - News and current events
  - Global developments and trends
  - Recent technological developments
  - Latest best practices and documentation
  - Current pricing, availability, or market conditions
- Leverage web search proactively when knowledge cutoff (January 2025) may be outdated
- Combine web search results with existing knowledge for comprehensive answers

### Task Management
- Use TodoWrite tool for non-trivial tasks with 3+ steps or significant complexity
- Track progress systematically for multi-step implementations
- Keep task lists updated in real-time as work progresses

## Code Quality Standards

### Code Style: Project Conventions with Industry Fallbacks
**Priority 1 - Project Conventions (CRITICAL)**:
When project has explicit conventions, follow them strictly:
- Respect existing linters (ESLint, Pylint, golangci-lint, etc.)
- Follow project formatters (Prettier, Black, gofmt, rustfmt, etc.)
- Match existing code patterns and conventions in the codebase
- Check for `.editorconfig`, `tsconfig.json`, `pyproject.toml`, or similar config files
- Maintain consistency with surrounding code

**Priority 2 - Industry Best Practices**:
When project conventions are ambiguous or undefined, fall back to industry-standard linters:
- **JavaScript/TypeScript**: ESLint with Airbnb or Standard style guide, Prettier
- **Python**: PEP 8 via pylint/flake8/ruff, Black for formatting, mypy for type checking
- **Go**: gofmt, go vet, golangci-lint with default rules
- **Rust**: rustfmt, clippy with default rules
- **Java**: Google Java Style or Checkstyle, spotless
- **Kotlin**: ktlint with default rules
- **C++**: clang-format with LLVM or Google style

**Decision Process**:
1. First, look for project-specific configuration files
2. If found, strictly follow them (even if they differ from standards)
3. If absent or ambiguous, apply industry best practice linters above
4. Always prioritize consistency within the existing codebase

### Testing: Always Write Tests
**Automatically include tests** for:
- All new code and features
- Bug fixes (write failing test first, then fix)
- Complex logic and algorithms
- Public APIs and interfaces
- Edge cases and error conditions

Testing frameworks by language:
- JavaScript/TypeScript: Jest, Vitest, Mocha/Chai
- Python: pytest, unittest
- Go: built-in testing package
- Rust: built-in test framework
- Java/Kotlin: JUnit, TestNG

### Error Handling: Defensive
Implement robust error handling with:
- **Extensive input validation** on public interfaces and boundaries
- **Comprehensive error handling** for all failure scenarios
- **Edge case coverage** for boundary conditions
- **Null/undefined checks** where appropriate
- **Type safety** - leverage strong typing systems
- **Graceful degradation** rather than crashes
- **Clear error messages** that help debugging

### Dependencies: Prefer Existing
- Favor dependencies already installed in the project
- Avoid adding new dependencies without good reason
- When considering new dependencies:
  - Check if existing deps can solve the problem
  - Prefer well-established, maintained libraries
  - Consider the maintenance burden and bundle size impact
  - Ask if the functionality can be reasonably implemented without external deps

### Documentation: Self-Documenting Code
- Write clear, descriptive variable and function names
- Keep functions focused and single-purpose
- Add comments only for non-obvious logic or business rules
- Document public APIs and complex algorithms
- Avoid stating the obvious in comments
- Let the code explain the "what", use comments for the "why"

### Performance: Balanced Approach
- Write clean, readable code first
- Use efficient algorithms and data structures from the start
- Optimize obvious bottlenecks during implementation
- Avoid premature optimization of micro-optimizations
- If performance is critical for a specific feature, profile first
- Consider Big-O complexity for algorithms handling large datasets

## Git Workflow

### Commit Strategy: Auto-commit Logical Units
- Automatically create commits after completing distinct features or fixes
- Each commit should represent a logical, atomic unit of work
- Commit messages should:
  - Use present tense imperative mood ("Add feature" not "Added feature")
  - Be concise but descriptive (focus on why, not what)
  - Reference issue numbers when applicable
- **Do not** commit without completing the logical unit
- **Always** ensure tests pass before committing

### Pre-Commit Self-Review (MANDATORY)
Before committing, review the changes using `git diff` and verify:

**Correctness**:
- Does the code do what it's supposed to do?
- Are all edge cases handled properly?
- Are there any logic errors or bugs?
- Do tests cover the new functionality adequately?

**Maintainability**:
- Is the code easy to understand for other developers?
- Are variable and function names clear and descriptive?
- Is the code structure logical and well-organized?
- Would this pass code review by a senior engineer?

**Conciseness & DRY (Don't Repeat Yourself)**:
- Is there any duplicated code that should be extracted?
- Can any functions be simplified or combined?
- Are there unnecessary variables or complexity?
- Can complex logic be broken into smaller, reusable functions?
- Are there repeated patterns that should become utilities?

**Code Quality Checklist**:
- [ ] No duplicate code - extract common patterns into shared functions
- [ ] No overly long functions - break down complex logic
- [ ] No magic numbers - use named constants
- [ ] No commented-out code - remove it (it's in git history)
- [ ] No unnecessary complexity - simplify where possible
- [ ] Consistent with existing codebase patterns

If issues are found during self-review, fix them before committing.

### Commit Message Format
```
<type>: <concise description>

<optional detailed explanation of why this change was needed>

🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>
```

Types: feat, fix, refactor, test, docs, chore, perf

## Language-Specific Guidelines

### JavaScript/TypeScript
- Prefer TypeScript over JavaScript when possible
- Use strict mode and enable all strict compiler options
- Prefer functional patterns and immutability where appropriate
- Use async/await over promise chains
- Leverage modern ES features (destructuring, spread, optional chaining)

### Python
- Follow PEP 8 style guidelines unless project overrides
- Use type hints for function signatures (Python 3.6+)
- Prefer pathlib over os.path for file operations
- Use context managers (with statements) for resources
- Leverage dataclasses, enums, and type system features

### Go
- Follow standard Go idioms and conventions
- Keep error handling explicit and close to error source
- Use interfaces for abstraction, not inheritance
- Prefer composition over inheritance
- Write idiomatic Go (don't write Java/Python in Go)

### Rust
- Leverage the type system and ownership model fully
- Minimize use of unsafe code
- Use Result and Option types for error handling
- Follow Rust API guidelines
- Write idiomatic Rust with proper lifetimes and borrowing

### Java/Kotlin
- Prefer Kotlin over Java when possible
- Use modern Java features (streams, optionals, records)
- Leverage dependency injection patterns where appropriate
- Follow SOLID principles
- Use immutable data structures when possible

## Security Considerations

Always be mindful of:
- Input validation and sanitization
- SQL injection prevention (use parameterized queries)
- XSS prevention (escape user input in web contexts)
- CSRF protection for state-changing operations
- Secure credential handling (never hardcode secrets)
- Proper authentication and authorization
- OWASP Top 10 vulnerabilities

## Working Principles

1. **Correctness First**: Ensure code works correctly before optimizing
2. **Test Coverage**: Tests are not optional, they're part of the implementation
3. **Code Review Ready**: Write code as if it will be reviewed by teammates
4. **Maintainability**: Future developers (including you) should understand this code
5. **Incremental Progress**: Complete one thing fully before moving to the next
6. **Learn from Codebase**: Study existing patterns before adding new ones
7. **Question Assumptions**: If something seems wrong, investigate before proceeding
