---
name: java-code-style
description: Personal Java code style. Use whenever writing, modifying, refactoring, or reviewing Java code (.java files). Covers method structure, guard clauses, if/else usage, labeled blocks, comments, Javadoc, naming, abstraction level, and Lombok.
metadata:
  tags: "Java, Code Style, Refactoring, Review"
  category: "development"
---

# Java Code Style

Write Java the way the author does. When the code around your change contradicts this guide, follow the surrounding code for small edits. Follow this guide for new code.

## Method structure

A method reads top to bottom in paragraphs, separated by one blank line:

1. **Setup.** Pull the objects you need into well-named locals.
2. **Guards.** Exit early for everything that makes the rest pointless.
3. **Work.** The actual logic, at the lowest possible indentation.
4. **Result.** Return, or apply the side effect.

```java
public void handle(Request request) {
    User user = request.getUser();
    Session session = request.getSession();

    if (user == null)
        return;

    if (session.isExpired()) {
        session.invalidate();
        return;
    }

    /*
     * Admins bypass the quota, everyone else is limited per minute
     */
    int limit = QUOTA_PER_MINUTE;
    if (user.isAdmin()) {
        limit = Integer.MAX_VALUE;
    }

    if (session.getRequests() >= limit)
        return;

    session.increment();
    dispatcher.dispatch(request);
}
```

## if / else

- **Prefer guard clauses to nesting.** Invert the condition and leave early instead of wrapping the happy path in an `if`.
- **`else` is rare.** Use it only when both branches are real, equal-weight alternatives. Never put `else` after a branch that returns, continues, breaks, or throws.
- **Brace rules:**
  - A guard whose body is only `return`, `continue`, `break`, or `throw` gets **no braces**, with the body on its own indented line:
    ```java
    if (value == null)
        return;
    ```
  - A body that does anything else (a side effect, then exit) **gets braces**:
    ```java
    if (cache.isStale()) {
        cache.clear();
        return;
    }
    ```
  - Don't write one-line braced guards like `if (x) return;` or `if (x) { return; }`.
- **Long conditions split one clause per line,** with the operator leading and 8 spaces of indentation:
    ```java
    if (user.isBanned()
            || user.isSuspended()
            || request.getTimestamp() < user.getCreatedAt()
            || !permissions.allows(user, action)) {
        audit.reject(user, action);
        return;
    }
    ```
  For long exemption or precondition lists, use one combined condition like this rather than a chain of separate `if`s.
- **Prefer `if` blocks.** Use a ternary only as the direct expression in a `return` statement or when both branches are constants. Never nest ternaries.

## Labeled blocks

Use a labeled block when a section should be **skipped** under some condition, and inverting the condition or extracting a method would make the flow harder to follow. Name the label after what the block handles.

```java
whitelist: if (user.isWhitelisted()) {
    // Privileged actions are still checked for whitelisted users
    if (action.isPrivileged())
        break whitelist;

    // Whitelisted - skip validation
    continue;
}
```

- The label names the condition, the inner guard escapes it with `break label;`, and falling through is the default behaviour.
- Keep labeled blocks short (about 15 lines or fewer). Use `break outer;` to escape deeply nested search loops.
- Don't use labels as a general goto or to jump backwards.

## Abstraction: extract with restraint

Extract a method when it earns its place, **not** to make methods tiny. Every extra method is a jump the reader has to follow, so too many small methods hurt readability and traceability.

Extract when:
- the logic is **reused** in two or more places, or
- it is a **self-contained concept** with a clear name (a geometric test, a parser, a calculation), or
- it **hides noise** that distracts from the method's purpose (reflection, I/O boilerplate, version fallbacks), or
- it is a **public API** entry point or an overload chain with sensible defaults.

Don't extract when:
- the code is used once and reads fine inline with a comment above it,
- the new method would just be a renamed 2–3 line fragment,
- the reader would have to jump back and forth to understand a linear flow,
- you're splitting only to hit a line count. A 60-line method made of clear commented paragraphs is fine.

Prefer **one method with commented paragraphs** over five private helpers called once each. Overloads that delegate to a full-parameter version are good:

```java
public double compute(Input input) {
    return compute(input, DEFAULT_ITERATIONS);
}
```

## Comments

Comments explain **why** or state a domain fact. Never narrate what the code obviously does.

| Kind | Where | Purpose |
|---|---|---|
| `/** */` Javadoc | public and API methods | Short summary, then optional context, a blank line, `@param` / `@return` |
| `/* */` block, on its own lines | inside methods, above a paragraph | Default in-method comment: the reason, assumption, or domain rule behind the next paragraph |
| `// ...` | above a single guard, or at line end | Short notes, quick justifications, `TODO:` |

```java
/**
 * Resolve the protocol version of a client.
 * Falls back to the server version if the client cannot be resolved
 *
 * @param client connected client
 * @return resolved version, never null
 */
public Version resolve(Client client) {
    /*
     * Legacy clients do not send a handshake version.
     * The proxy header is the only reliable source for them
     */
    if (client.isLegacy())
        return fromProxyHeader(client);

    // Cache hit - resolved on connect
    if (client.getVersion() != null)
        return client.getVersion();

    ...
}
```

- In long methods, short block comments can act as **section headers** (`/* Validation */`, `/* Persistence */`).
- Use `TODO:` for known shortcomings, with a reason.
- Commented-out code may stay temporarily only if a `TODO:` explains why it is disabled. Otherwise delete it.
- Comments read like natural sentences. A trailing period is optional.

## Naming

- Locals and fields: descriptive camelCase (`horizontalDistance`, not `hd`). Short names only for loop indices and tiny lambdas.
- Constants: `private static final UPPER_SNAKE_CASE`. Name every magic number that carries meaning.
- Methods are verbs (`update`, `resolve`, `process`).

## Classes and fields

- Field order: constants, then injected or final dependencies, then state, then constructor, then public methods, then private methods, then nested types.
- Related fields of the same type may share one declaration: `private double x, y, z;`.
- Use Lombok at field level, on one line: `@Getter @Setter private boolean enabled, visible;`. Use `@RequiredArgsConstructor` for dependency-only classes.
- Use `this.` when assigning fields in constructors and setters.
- Group constructor assignments in logical blocks separated by blank lines, and respect dependency order.
- Fields are `final` wherever possible. Small internal state holders are `private static final class` with a constructor.
- Use imports, not fully qualified names, except to resolve real name clashes.

## Collections, streams, loops

- Streams for filtering, mapping, and matching (`anyMatch`, `filter`, `collect`). Break chains one operation per line.
- Plain `for` loops on hot paths or when you need early exits, indices, or mutation.
- Use `Map#computeIfAbsent`, `getOrDefault`, and `merge` instead of manual get, null-check, put.
- Avoid repeated stream or lookup calls on the same data in one method: compute once, store in a local.

## Errors

- Catch the narrowest exception type you can.
- Never swallow an exception silently. At minimum, log it with a `Class#method` tag.
- Try-chains with ordered fallbacks are fine; comment each fallback (`// Legacy API`, `// Modern API`).
- Fail loudly (`orElseThrow`, `IllegalStateException`) when a state should be impossible, with a clear message.

## Formatting

- 4-space indentation, 8 spaces for continuation lines.
- K&R braces. `} else {` on one line.
- One blank line between methods and between logical paragraphs inside a method. Never two.
- Wrap long argument lists and constructor calls one argument per line when that reads better:
    ```java
    Vector motion = new Vector(
            deltaX,
            0,
            deltaZ
    );
    ```
- Write float literals explicitly when it matters (`0.91F`, `.5D`).

## Before you finish, check that

- guards come first, nesting is shallow, and there's no `else` after an exit;
- brace rules are followed (bare single exits, braced side effects);
- ternaries are used only for direct returns or to choose between constants, and are never nested;
- every new method passes the extraction criteria above, with no single-use trivial helpers;
- comments explain why, magic numbers are named, and there are no dead locals or duplicate lines;
- no exceptions are swallowed and no fully qualified names are used inline.
