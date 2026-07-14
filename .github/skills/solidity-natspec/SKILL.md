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

## Workflow

1. Inspect the Solidity file and identify the relevant item to document.
   - Prioritize contracts, public/external functions, constructor logic, state variables, errors, and events.
   - Prefer the file currently open in the editor when the request is about that file.

2. Read the implementation before writing comments.
   - Understand the behavior, modifiers, access controls, and external interactions.
   - Keep comments aligned with the actual code rather than describing intended behavior loosely.

3. Write concise NatSpec comments using the appropriate tags.
   - Use `@title` for a high-level summary of a contract when helpful.
   - Use `@notice` or `@dev` for important implementation notes when useful.
   - Use `@param` for each function parameter.
   - Use `@return` for each return value when the function returns data.
   - Use `@inheritdoc` only when reusing inherited documentation intentionally.
   - Use `@custom:...` sparingly and only when the project already uses such tags.

4. Follow repository conventions.
   - Keep comments short and practical.
   - Avoid redundant wording that simply repeats the function name.
   - Document security-sensitive behavior, permissions, and assumptions when relevant.
   - Preserve the existing style of the file if there is already a NatSpec pattern to follow.

5. Validate the result.
   - Ensure the comments are syntactically correct and placed above the relevant declaration.
   - Confirm they do not contradict the implementation.
   - If the file is part of a Solidity test or script, keep the comments lightweight unless they add real value.

## Writing Guidelines

- Prefer plain English that is easy for other Solidity developers to scan.
- Describe behavior, not implementation trivia unless it materially affects usage.
- Mention restrictions such as onlyOwner, onlyEntryPoint, or reverts when they matter.
- For constructors, explain what is initialized or configured.
- For errors and events, explain the meaning of the condition or signal.

## Completion Checklist

A task is complete when:
- the relevant Solidity item has a NatSpec comment
- the comment is accurate and specific
- the comment uses the correct tags for the context
- the documentation improves readability without being overly verbose

## Example prompts

- "Add NatSpec comments to this Solidity contract and its public functions."
- "Document the constructor and external functions in this file."
- "Improve the NatSpec comments for this Solidity interface."
