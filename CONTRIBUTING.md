# Contributing to Orthodoxia (Orthoxia)

Thank you for your interest in Orthodoxia, an offline-first Coptic Orthodox companion app built with Flutter. Contributions of all sizes are welcome — code, tests, documentation, Arabic/English wording, accessibility fixes, and careful verification of liturgical data.

## Getting started

1. Fork this repository and clone your fork.
2. Install the Flutter SDK (stable channel) and run `flutter pub get`.
3. Run the app with `flutter run`. Note: some features use Firebase; the app is designed to work offline-first, so please do not commit any personal Firebase configuration, keys, or credentials.
4. Before opening a pull request, run:
   - `flutter analyze`
   - `flutter test`

## How to contribute

- **Look for `good first issue` labels** if you are new to the project. Comment on the issue before starting so work is not duplicated.
- **Open an issue first** for larger changes (new features, data-format changes, or anything touching liturgical content) so we can agree on the approach.
- Keep pull requests focused: one fix or feature per PR, with a clear description of what changed and how you tested it.
- Write commit messages that explain the change (for example, `Fix RTL padding on the Agpeya screen`).

## Content accuracy

Orthodoxia includes liturgies (Kholagy), the Synaxarium, the Agpeya, and hymns. Accuracy matters more than speed:

- When correcting or adding liturgical text, cite your source in the issue or pull request (book, edition, or a trusted reference).
- Do not copy large amounts of copyrighted text from modern publications. Short factual corrections with a cited source are welcome.
- Arabic and Coptic wording changes should be reviewed carefully; please explain the reason for the change.

## Accessibility and localization

The app is used in Arabic (RTL) and English. When changing UI:

- Check both RTL and LTR layouts.
- Use semantic labels for icon-only buttons.
- Make sure text remains readable at larger system font sizes.

## Reporting bugs

Please include: what you did, what you expected, what actually happened, your platform (Android/iOS/web/desktop), and screenshots if the problem is visual. Never include passwords, tokens, or personal data in an issue.

## License

By contributing, you agree that your contributions will be licensed under the MIT License that covers this project (see `LICENSE`).
