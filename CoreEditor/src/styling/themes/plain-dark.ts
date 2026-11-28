import { EditorColors, EditorTheme } from '../types';
import { buildPlainTheme } from './plain';

const colors: EditorColors = {
  accent: '#e5e5ea',
  text: '#e5e5ea',
  comment: '#8e8e93',
  background: '#1e1e1e',
  caret: '#0a84ff',
  selection: '#3f638b',
  activeLine: '#ffffff0d',
  matchingBracket: '#ffffff26',
  lineNumber: '#6e6e73',
  searchMatch: '#a8801f80',
  selectionHighlight: '#ffffff14',
  visibleSpace: '#48484a',
  lighterBackground: '#ffffff14',
  bracketBorder: '#ffffff40',
};

export default function PlainDark(): EditorTheme {
  return buildPlainTheme(colors, '#8e8e93', 'dark');
}

export { colors };
