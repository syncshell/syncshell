.pragma library

// Control sizes measured from the Omarchy panel at scale 1, in logical px.
var CONTROL_HEIGHT = 28;
var SMALL_CONTROL_HEIGHT = 22;
var CONTENT_WIDTH = 384;
var SECTION_SPACING = 12;
var COPY_FEEDBACK_MS = 1800;
// Room for DMS focus rings (offset 3 + width up to 3) inside clipped views.
var FOCUS_RING_ROOM = 6;
// Omarchy's action notices stay this long, then fade out.
var NOTICE_VISIBLE_MS = 10000;
var NOTICE_FADE_MS = 350;
// Toolbar rows: actions sit close together, the selector keeps more room.
var ACTION_GAP = 6;
var SELECTOR_GAP = 12;
// The open list of a selector.
var LIST_GAP = 4;
var LIST_PADDING = 6;
var STATUS_DOT = 7;
// What the pointer has to hit for the dot's tooltip.
var STATUS_TARGET = 15;
// The view options over a short list may reach below it.
var VIEW_OPTIONS_ROOM = 340;
// One card detail line, icon or not; cards reserve room for three.
var DETAIL_LINE_EXTRA = 6;
