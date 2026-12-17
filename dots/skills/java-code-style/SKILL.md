---
name: java-code-style
description: Personal Java code style. Use whenever writing, modifying, refactoring, or reviewing Java code (.java files). Covers method structure, guard clauses, if/else usage, labeled blocks, comments, Javadoc, naming, abstraction level, and Lombok.
metadata:
  tags: "Java, Code Style, Refactoring, Review"
  category: "development"
---

# Java Code Style

Write Java so the reader can follow the work from top to bottom. Match the surrounding layout for small edits and leave unrelated code alone. Follow this guide for new or rewritten logic; don't copy nearby style drift.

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
     * Admins bypass the per-minute quota so they can handle incidents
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
- **`else` is rare.** Use it when both branches do meaningful work and execution rejoins afterward. If one branch exits, make it a guard and let the other fall through.
- **Brace rules:**
  - A guard whose body is only `return`, `continue`, `break`, or `throw` gets **no braces**, with the body on its own indented line:
    ```java
    if (value == null)
        return;
    ```
  - A body that does anything else **gets braces**, even for one assignment or call:
    ```java
    if (cache.isStale()) {
        cache.clear();
        return;
    }
    ```
  - Don't put a guard and its body on the same line: no `if (x) return;` or `if (x) { return; }`.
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
- **Prefer `if` blocks.** Use a ternary only as the direct expression in a `return` statement or to map a condition to one of two constants. Never nest ternaries.
  - Allowed: `return cached == null ? resolveVersion() : cached;` or `int status = ready ? STATUS_READY : STATUS_PENDING;`.
  - Use an `if` for computed assignments such as `Version version = cached == null ? resolveVersion() : cached;`. Don't hide nonconstant choices inside arguments, conditions, or larger expressions.

## Labeled blocks

Use a labeled block when a section should be **skipped** under some condition, and inverting the condition or extracting a method would make the flow harder to follow. Name the label after what the block handles.

```java
whitelist: if (user.isWhitelisted()) {
    // Whitelisting does not waive validation for privileged actions
    if (action.isPrivileged())
        break whitelist;

    continue;
}
```

- Use `label: if (...)` for a conditional section or `label: { ... }` for a named phase. `break label;` resumes after that block without exiting the method or loop.
- Keep each label focused on one decision or phase. Use `break outer;` to escape deeply nested search loops, not labels as a substitute for ordinary control flow.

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

Comments explain **why**, state a domain fact, or mark a phase in a longer method. Don't paraphrase the next line.

- **`/* ... */` above a logical paragraph** is the default inside methods. Explain the assumption, ordering, thread requirement, or compatibility quirk that makes the code necessary. Use a short heading such as `/* Register checks before accepting connections */` when a phase name is enough.
- **`//` above a single guard or statement** is for a short note that doesn't need a paragraph. Keep trailing comments rare and local to the value or expression they clarify.
- **Javadoc documents contracts**, especially exposed APIs such as `@ApiInclude` methods. Don't document a trivial getter or an internal method just because it is `public`. Start with a short summary, add useful context, then leave a blank line before any `@param`, `@return`, or `@throws` tags. Mention units, nullability, fallbacks, or side effects when callers need to know.
- Use `TODO:` with a reason or a concrete next step. Remove stale experiments and commented-out debug prints; keep disabled code temporarily only if a `TODO:` explains why.
- Use natural sentences. A final period is optional; short headings don't need one.

```java
/**
 * Resolve the protocol version of a client.
 * Falls back to the server version if no client version was recorded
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

    // Modern clients negotiate their version when they connect
    Version version = client.getVersion();
    if (version != null)
        return version;

    return serverVersion;
}
```

## Naming

- Locals and fields: descriptive camelCase (`horizontalDistance`, not `hd`). Short names only for loop indices and tiny lambdas.
- Constants: `private static final UPPER_SNAKE_CASE`. Name every magic number that carries meaning.
- Methods are verbs (`update`, `resolve`, `process`).

## Classes and fields

- Field order: constants, then injected or final dependencies, then state, then constructor, then public methods, then private methods, then nested types.
- Related fields of the same type may share one declaration: `private double x, y, z;`.
- Prefer field-level Lombok for selective accessors, on one line: `@Getter @Setter private boolean enabled, visible;`. A class-level `@Getter` is fine when all fields should be readable. Use `@RequiredArgsConstructor` when the constructor only assigns required fields.
- Use `this.` when assigning fields in constructors and setters.
- Group constructor assignments in logical blocks separated by blank lines, and respect dependency order.
- Fields are `final` wherever possible. Small internal state holders are `private static final class` with a constructor.
- Use imports, not fully qualified names, except to resolve real name clashes.

## Collections, streams, loops

- Use streams for filtering, mapping, and matching (`anyMatch`, `filter`, `collect`). Put each operation on its own continuation line when a chain spans multiple operations.
- Plain `for` loops on hot paths or when you need early exits, indices, or mutation.
- Use `Map#computeIfAbsent`, `getOrDefault`, and `merge` instead of manual get, null-check, put.
- Avoid repeated stream or lookup calls on the same data in one method: compute once, store in a local.

## Errors

- Catch the narrowest exception type you can.
- Don't swallow unexpected exceptions. Propagate them or log them with a `Class#method` tag.
- For an expected exception that selects a compatibility fallback, catch the specific type and explain why the fallback is expected. Don't log routine misses as failures or leave a bare `// ignored`.
- Fail loudly (`orElseThrow`, `IllegalStateException`) when a state should be impossible, with a clear message.

## Formatting

- 4-space indentation, 8 spaces for continuation lines.
- K&R braces: opening brace on the declaration or condition line, `} else {` and `} catch (...) {` on one line.
- One blank line between methods and between logical paragraphs inside a method. Never two.
- Aim for 120 columns. Wrap where it clarifies conditions, arguments, or chains; don't reflow unrelated lines just to hit the target.
- Wrap long argument lists and constructor calls one argument per line when that reads better:
    ```java
    Vector motion = new Vector(
            deltaX,
            0,
            deltaZ
    );
    ```
- Write float literals explicitly when it matters (`0.91F`, `.5D`).

## Tests

- Name tests for the behavior and condition in camelCase, e.g. `usesFallbackWhenVersionIsMissing`.
- Keep setup, action, and assertions in a readable sequence. Let names and assertions carry the intent; use comments only for non-obvious fixtures or domain assumptions.

## Before you finish, check that

- guards come first, nesting is shallow, and there's no `else` after an exit;
- brace rules are followed (bare single exits, braced side effects);
- ternaries are used only for direct returns or to choose between constants, and are never nested;
- every new method passes the extraction criteria above, with no single-use trivial helpers;
- comments explain why or orient the reader, and Javadoc tells callers what they need to know;
- magic numbers are named, unexplained exception catches are gone, and fully qualified names appear only to resolve real clashes.
