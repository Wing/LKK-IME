# LKK brand assets

Approved identity: Swift Ink (angel) and Fractured Wing (devil). The two appearances share the same writing stroke. The heart is a negative-space detail in the devil mark; gold is reserved for a brief, optional brand animation.

## Source assets

- [Angel app icon](app-angel.svg) / [Devil app icon](app-devil.svg): 1024 × 1024 SVG sources.
- [Angel mark](mark-angel.svg) / [Devil mark](mark-devil.svg): transparent vector marks.
- [Angel menu mark](menu-angel.svg) / [Devil menu mark](menu-devil.svg): simplified monochrome vector sources for small sizes.
- [Devil animation](motion-devil.svg): one-shot, non-looping visual reference for the golden-heart detail.
- [Angel animation](motion-angel.svg): matching one-shot light appearance.
- [System input-source icon](menu-system.svg): high-contrast purple badge for the system-managed menu.
- [Phrase editor angel](phrase-angel.svg) / [Phrase editor devil](phrase-devil.svg): companion application icons.

Palette: LKK purple `#6941C6`, deep violet `#39236F`, golden accent `#F9D57B`.

All artwork is original project artwork. The repository's BSD-3-Clause license applies.

## Appearance requirements

The appearance preference offers three choices: Follow System (default), Always Angel, and Always Devil. It updates the app, preferences, phrase editor and About appearance without changing typing, candidate and keyboard behavior. The system input-source icon is a separate high-contrast static asset: macOS owns it and its documented API accepts a fixed file name. The About animation respects Reduce Motion and never delays or alters typing.

The build script generates the corresponding icon files and bundles the local artwork before signing.
