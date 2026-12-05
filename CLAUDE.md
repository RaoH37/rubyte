# CLAUDE.md

## Coding rules

- Code is written in English (identifiers, messages, etc.).
- Comments are written in English.
- Do not add comments unless explicitly requested, or unless the function is genuinely complex.
- Follow RuboCop recommendations (see `.rubocop.yml`: Ruby 3.3 target, max line length 120, new cops enabled). Run `bundle exec rubocop` on changed files.
- Keep `# frozen_string_literal: true` at the top of every Ruby file.

## Git

- Never add a `Co-Authored-By` trailer (e.g. `Co-Authored-By: Claude ...`) to commit messages.
