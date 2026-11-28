import { EditorView } from '@codemirror/view';
import { EditorColors, EditorTheme, ColorScheme } from '../types';
import { buildTheme, buildHighlight, tags } from '../builder';

/**
 * Plain, distraction-free themes: uniform text, bold headings of the same size,
 * dimmed Markdown symbols and no tinted backgrounds.
 */
export function buildPlainTheme(colors: EditorColors, dimmed: string, scheme: ColorScheme): EditorTheme {
  const headings = [1, 2, 3, 4, 5, 6].map(level => {
    const cls = `.cm-md-heading${level}`;
    return `${cls}, *:has(> ${cls})`;
  }).join(', ');

  const overrides = EditorView.theme({
    [headings]: { fontSize: 'inherit !important' },
    '.cm-md-header': { fontWeight: 'bold' },
    '.cm-md-inlineCode': { backgroundColor: 'transparent' },
  }, { dark: scheme === 'dark' });

  // Order matters, later rules win
  const highlight = buildHighlight(colors, [
    {
      tag: [
        tags.keyword, tags.modifier, tags.operator, tags.operatorKeyword,
        tags.literal, tags.inserted, tags.tagName, tags.deleted, tags.macroName,
        tags.className, tags.definition(tags.propertyName), tags.definition(tags.typeName),
        tags.function(tags.variableName), tags.function(tags.propertyName),
        tags.typeName, tags.attributeName, tags.annotation, tags.namespace, tags.self, tags.changed,
        tags.atom, tags.bool, tags.number, tags.special(tags.variableName),
        tags.escape, tags.string, tags.regexp, tags.special(tags.string), tags.propertyName,
        tags.heading, tags.quote,
      ],
      color: colors.text,
    },
    {
      tag: [
        tags.processingInstruction, tags.contentSeparator, tags.meta, tags.comment,
        tags.url, tags.link, tags.linkMark, tags.quoteMark, tags.listMark, tags.codeMark,
        tags.codeInfo, tags.tableMark,
      ],
      color: dimmed,
    },
  ], scheme);

  return {
    colors,
    extension: [buildTheme(colors, scheme), overrides, highlight],
  };
}
