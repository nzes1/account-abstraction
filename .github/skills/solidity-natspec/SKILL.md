---
name: solidity-natspec
description: "Use when: you need to add or improve NatSpec comments for a Solidity file, contract, function, event, error, or state variable in this workspace."
---

# Solidity NatSpec Writing Skill

Use this skill when you need to add or improve NatSpec comments for Solidity code in this repository.

## Goal

Produce clear, concise, and accurate NatSpec documentation that helps readers understand:
- what a contract, function, event, error, or state variable does
- important assumptions, access rules, and side effects
- expected inputs, outputs, and revert conditions

At the same time, preserve valuable implementation comments that explain non-obvious logic inside functions or code blocks.

## Workflow

1. Inspect the Solidity file and identify the relevant item to document.
   - Prioritize contracts, public/external functions, constructor logic, state variables, errors, and events.
   - Prefer the file currently open in the editor when the request is about that file.

2. Read the implementation before writing comments.
   - Understand the behavior, modifiers, access controls, and external interactions.
   - Read any existing inline comments before deciding whether they should contribute to the NatSpec or remain in the implementation.

3. Write concise NatSpec comments using the appropriate tags.
   - Use `@title` for a high-level summary of a contract when helpful.
   - Use `@notice` or `@dev` for important implementation notes when useful.
   - Use `@param` for each function parameter.
   - Use `@return` for each return value when the function returns data.
   - Use `@inheritdoc` only when reusing inherited documentation intentionally.
   - Use `@custom:...` sparingly and only when the project already uses such tags.

4. Handle existing inline comments carefully.
   - Distinguish between implementation comments and missing documentation.
   - If an inline comment simply describes what a function, variable, or block does at a high level, use it to help write the NatSpec and remove or consolidate it if it becomes redundant.
   - If inline comments provide detailed explanations of implementation decisions, reasoning, edge cases, security considerations, algorithms, invariants, or multi-step workflows, keep them inside the code.
   - Do not move detailed implementation explanations into the NatSpec. NatSpec should remain concise while implementation details stay close to the code they explain.
   - When preserving detailed inline comments, improve their wording if necessary by making them clearer, more concise, and grammatically correct without changing their meaning or level of detail.
   - Preserve the intent, placement, and usefulness of detailed implementation comments rather than replacing them with NatSpec alone.

5. Follow repository conventions.
   - Keep NatSpec comments short and practical.
   - Avoid redundant wording that simply repeats the function name.
   - Document security-sensitive behavior, permissions, and assumptions when relevant.
   - Preserve the existing documentation style of the file.

6. Validate the result.
   - Ensure the comments are syntactically correct and placed above the relevant declaration.
   - Confirm they do not contradict the implementation.
   - Confirm that detailed implementation comments have been preserved where they improve code readability.
   - If the file is part of a Solidity test or script, keep the comments lightweight unless they add real value.

## Writing Guidelines

### NatSpec

- Prefer plain English that is easy for other Solidity developers to scan.
- Describe behavior, not implementation trivia unless it materially affects usage.
- Mention restrictions such as onlyOwner, onlyEntryPoint, or reverts when they matter.
- For constructors, explain what is initialized or configured.
- For errors and events, explain the meaning of the condition or signal.

### Inline Implementation Comments

- Keep detailed comments close to the code they explain.
- Preserve comments that explain *why* something is done rather than only *what* is done.
- Preserve comments describing algorithms, security reasoning, gas optimizations, edge cases, assumptions, invariants, or complex state transitions.
- Improve wording for clarity when appropriate, but do not substantially shorten or relocate these comments.
- Remove or consolidate only comments that merely restate obvious code or duplicate the newly added NatSpec.

## Completion Checklist

A task is complete when:
- the relevant Solidity item has a NatSpec comment
- the comment is accurate and specific
- the comment uses the correct tags for the context
- detailed implementation comments remain inside functions when they improve understanding
- preserved implementation comments have been refined for clarity when appropriate
- redundant comments have been removed without losing useful explanations
- the documentation improves readability without being overly verbose

## Example prompts

- "Add NatSpec comments to this Solidity contract and its public functions."
- "Document the constructor and external functions in this file."
- "Improve the NatSpec comments for this Solidity interface."
- "Add NatSpec comments while preserving and improving detailed inline implementation comments."