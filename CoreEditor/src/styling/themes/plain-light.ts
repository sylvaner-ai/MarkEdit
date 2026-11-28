import { EditorColors, EditorTheme } from '../types';
import { buildPlainTheme } from './plain';

const colors: EditorColors = {
  accent: '#1d1d1f',
  text: '#1d1d1f',
  comment: '#8e8e93',
  background: '#fbfbfb',
  caret: '#007aff',
  selection: '#b3d7ff',
  activeLine: '#0000000a',
  matchingBracket: '#0000001a',
  lineNumber: '#a1a1a6',
  searchMatch: '#fae17d80',
  selectionHighlight: '#0000000f',
  visibleSpace: '#c7c7cc',
  lighterBackground: '#0000000d',
  bracketBorder: '#00000033',
};

export default function PlainLight(): EditorTheme {
  return buildPlainTheme(colors, '#8e8e93', 'light');
}

export { colors };
