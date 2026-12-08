# UI/UX rules for educational action games, ages 8-14 (web, PC, phone)

Researched 2026-12-08. In the "Inferences" sections, numbers are design recommendations derived from the cited figures, not published standards. "canvas px" = pixels in the 1280x720 design canvas.

## 1. Touch target size, spacing, and translation to a 1280x720 canvas

### Takeaway
Adult platform minimums are 44-48 logical units, and NN/g asks about 2 cm for young children. On a phone a 1280x720 canvas is shrunk to roughly half, so use about 96 canvas px as the floor and 112-128 for main actions.

### Cited Findings
- NN/g: young children need touch targets of at least 2cm x 2cm, four times the area of the 1cm x 1cm adult recommendation. No spacing figure is given. [NN/g, children's physical development](https://www.nngroup.com/articles/children-ux-physical-development/)
- Same article: under 9, dragging, scrolling and clicking small objects with a mouse are hard; limit motor-coordination demands under 8; ages 9-12 can drag/scroll and coordinate keyboard plus mouse; by about 11 physical interaction range matches adults. [NN/g](https://www.nngroup.com/articles/children-ux-physical-development/)
- Until about 9, children prefer touchscreens and trackpads over mouse and keyboard. [NN/g, children's usability](https://www.nngroup.com/articles/childrens-websites-usability-issues/)
- WCAG 2.2 SC 2.5.8 (AA): pointer targets at least 24x24 CSS px; smaller ones pass only if a 24px circle centred on each does not intersect another target or circle. SC 2.5.5 (enhanced) uses 44x44 CSS px. [W3C Understanding 2.5.8](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html)
- Android/Material: at least 48x48dp, 8dp or more apart; a 24dp icon can be padded to a 48dp hit area. [Android Accessibility Help](https://support.google.com/accessibility/android/answer/7101858?hl=en)
- Apple's minimum is 44x44pt (seen via search summary of secondary pages, not the HIG itself). [Adrian Roselli, target size](https://adrianroselli.com/2019/06/target-size-)
- Game Accessibility Guidelines (basic): interactive elements and virtual controls large and well spaced, especially on touch. (Intermediate): elements needing accuracy should be stationary. (Advanced): 0.5 s cool-down between inputs. [GAG full list](https://gameaccessibilityguidelines.com/full-list/)
- Preschool research (younger than this audience): children rest wrists on the bottom edge of tablets, causing accidental taps on edge hotspots; tapping is intuitive, pinch and flick are harder. [Sesame Workshop paper, via Joan Ganz Cooney Center](https://joanganzcooneycenter.org/?p=19607) (read via search summary only)
- Google: use simple gestures (draw, swipe, drag); avoid multi-finger, double-tap and pinch unless for older kids or essential. [Google, designing engaging apps for kids](https://developers.google.com/building-for-kids/designing-engaging-apps)

### Inferences
Scale math. Scale = min(viewportW/1280, viewportH/720) in CSS px. The viewport sizes are typical assumed values, not sourced; browser toolbars lower them further.

| Phone landscape viewport (CSS px) | Scale | 48 CSS px equals | 44 CSS px equals |
|---|---|---|---|
| 800x360 | 0.50 | 96 canvas px | 88 |
| 844x390 | 0.54 | 89 | 81 |
| 932x430 | 0.60 | 80 | 74 |

- Design for scale 0.5: 1 CSS px = 2 canvas px.
- Physical size: on a phone about 6.5 cm tall in landscape, 720 canvas px is about 6 cm, so 100 canvas px is about 8 mm. NN/g's 2 cm would be about 240 canvas px (a third of screen height). That is aimed at "young children"; for 8-14 treat it as an aspiration for the one or two most-used action buttons at most.
- Recommended rules:
  - Hard floor for any tappable thing: 96x96 canvas px (hit area, the art may be smaller).
  - Menu/primary buttons: height 112 or more, width 240 or more.
  - Combat action buttons: 128-160 diameter; joystick base 200-240.
  - Gap between hit areas: at least 16 canvas px (= Material's 8dp), 24-32 between action buttons or beside a destructive button.
  - Keep controls at least 32 canvas px from screen edges and respect notches/home indicator; place thumb controls in lower-left and lower-right corners, nothing else tappable along the bottom centre.
  - Core play: tap and one-thumb drag only; no required pinch, double tap, long-press or two simultaneous precise gestures.
  - PC: same layout works; add full keyboard control, avoid required drag for under-9s.
- WCAG's 24 CSS px (48 canvas px) is a legal-style floor, not a child-friendly target.

### Gaps
- No source found giving a numeric target size specifically for ages 8-14. Anthony et al.'s MTAGIC studies show children miss small targets more than adults, but no recommended size was retrieved ([preprint](https://init.cise.ufl.edu/wp-content/uploads/sites/378/2019/03/anthony-et-al-IJHCS2019-MTAGIC-final-preprint.pdf), not read in full).
- Sesame Workshop's own size numbers were not retrieved.
- Apple HIG and Material 3 pages were not fetched directly.
- No source fetched on safe areas.

## 2. Text contrast, font size, line length, bilingual text

### Takeaway
Use 4.5:1 for text and 3:1 for UI graphics and large text. Phone text on a half-scaled canvas needs to be far bigger than it looks in the editor: body about 32-36 canvas px at minimum.

### Cited Findings
- WCAG 2.2: text contrast at least 4.5:1 (1.4.3), large text 3:1; large = at least 18pt, or 14pt bold; required UI components and graphics 3:1 against adjacent colours (1.4.11). [WCAG 2.2](https://www.w3.org/TR/WCAG22/)
- WCAG 1.4.12 (text must survive user overrides of): line height 1.5x, paragraph spacing 2x, letter spacing 0.12x, word spacing 0.16x font size. [WCAG 2.2](https://www.w3.org/TR/WCAG22/)
- WCAG 1.4.8 (AAA): lines no longer than 80 characters (40 CJK), line spacing at least 1.5. [W3C Understanding 1.4.8](https://www.w3.org/WAI/WCAG22/Understanding/visual-presentation.html)
- Xbox XAG 101 minimum default text size (height from descender to ascender): console 26px at 1080p; PC 18px at 1080p; mobile 18px at 100 DPI, 36px at 200 DPI, 72px at 400 DPI. Scalable to 200%. [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101) (page says it is archived; current version at [docs.xbox.com](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display), not fetched)
- XAG 101 also: at least one sans-serif option; fonts must include complete character sets for all supported languages; sentence case for lines of text; left-aligned (not centred or justified) text blocks; line width 80 characters max, spacing 1.5; icon-internal text meets the same minimum. [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
- NN/g font size: about 14pt for young children, about 12pt for older children; keep text short, children skip long instructions; older children scan. [NN/g](https://www.nngroup.com/articles/childrens-websites-usability-issues/)
- GAG: high contrast between text/UI and background; never colour alone for essential information; readable default size; let players advance text at their own pace. [GAG](https://gameaccessibilityguidelines.com/full-list/)
- Adult study: 3-line subtitles caused higher cognitive load than 2-line, with no comprehension difference. [Szarkowska & Gerber-Morón](https://discovery.ucl.ac.uk/10054421/3/Szarkowska_Two%20or%20three%20lines_a%20mixed-methods%20study%20on%20subtitle%20processing%20and%20preferences_plain_FINAL.pdf) (search summary)
- Study of 112 adult Chinese learners of English: bilingual subtitles aided comprehension as much as L1-only and more than L2 captions; viewers spent more time on the L1 line. [Cambridge, SSLA eye-tracking study](https://www.cambridge.org/core/journals/studies-in-second-language-acquisition/article/examining-the-effectiveness-of-bilingual-subtitles-for-comprehension-an-eyetracking-study/D3E6D4CDE5C5023CE085E95CA4D18ACE) (search summary)

### Inferences
- At scale 0.5, WCAG large text (24 CSS px regular, about 18.7 bold) = 48 canvas px regular or about 37 bold. Anything smaller needs 4.5:1. Simplest rule: require 4.5:1 for all text.
- NN/g 12-14pt = about 16-19 CSS px = 32-38 canvas px at scale 0.5.
- Conflict: XAG's mobile minimum (18/100 inch, about 4.6 mm) is about 55 canvas px on the assumed phone, much larger than NN/g or typical app body text. A dense 1280x720 game UI cannot easily meet it by default; offer a "large text" setting that reaches it.
- Proposed type scale (canvas px): title 64-80; button label 40-48; body/story/quiz 36 (floor 32); HUD numbers 40+; secondary caption 28 absolute floor, never for essential information. On PC-only layouts 24 would satisfy XAG's 18px@1080p (= 12 px at 720p) comfortably.
- Text over battle scenes or art: put on a panel of 80-90% opacity or add a 3-4 px dark outline; check contrast against the lightest background behind it.
- Line length: 45-65 characters per line, never over 80; a text box of about 800-960 canvas px at 36 px; line height 1.4-1.5; at most 2-3 short sentences per dialogue card.
- Bilingual stacking:
  - Prefer one language at a time with a visible toggle; make stacked bilingual an option.
  - When stacked: learner's primary language on top at full size and full contrast; second language below at 75-85% size (not under 28), lighter weight or secondary colour that still passes 4.5:1, with 8-12 px between the pair and 24+ between pairs.
  - One line each per idea (2 lines total preferred; 4 is the practical ceiling for a card); do not interleave wrapped paragraphs.
  - Short button labels: one language only, or the box must be tested with both; never shrink below the floor to fit.
  - Voice-over in one language at a time.
- If the game is Vietnamese + English, pick a font with full Vietnamese glyphs and use line height of 1.4 or more so stacked diacritics do not collide.

### Gaps
- No research found on stacked bilingual text in games or for children aged 8-14; the bilingual rules above rest on adult subtitle studies and judgment.
- WCAG 3.1.2 (Language of Parts), relevant to mixed-language web content, was not retrieved (page truncated). A canvas game also exposes no text to screen readers by itself; not researched.

## 3. Feedback, navigation, cognitive load, icons, HUD, level select, result screens

### Takeaway
Acknowledge every press within about 100 ms with visual plus sound, keep UI motion at 100-400 ms, keep one obvious path with labelled icons, and keep the combat HUD minimal. Results should reward effort and offer an immediate retry.

### Cited Findings
Feedback and motion
- NN/g: about 100 ms for button/toggle feedback; modals 200-300 ms in; popups about 300 ms in, 200-250 ms out; most animations 100-400 ms; 500 ms and up feels slow; ease-out for entering elements. [NN/g animation duration](https://www.nngroup.com/articles/animation-duration/)
- Children expect things to respond to taps and like sound and animation; they struggle with error messages. [NN/g](https://www.nngroup.com/articles/childrens-websites-usability-issues/)
- Google: combine sound, visuals and text for feedback; on errors respond positively and get the child back into the activity quickly; hint with arrows, highlights or pulses. [Google](https://developers.google.com/building-for-kids/designing-engaging-apps)
- WCAG: auto-starting motion lasting over 5 s alongside other content must be pausable (2.2.2); nothing flashing more than 3 times per second unless below thresholds (2.3.1); interaction-triggered motion can be disabled unless essential (2.3.3, AAA). [WCAG 2.2](https://www.w3.org/TR/WCAG22/)

Navigation and cognitive load
- Redundant/multiple navigation paths confuse children; young children use prominent in-page back buttons; avoid scrolling for young children; narrow age bands (3-5, 6-8, 9-12) matter. [NN/g](https://www.nngroup.com/articles/childrens-websites-usability-issues/)
- Keep navigation always visible; use familiar icons (home, back, play, pause); avoid text-only buttons for non-readers. [Google](https://developers.google.com/building-for-kids/designing-engaging-apps)
- GAG: start the game without multiple menu levels; interactive tutorials; simple language; separate volume/mute for effects, speech, music (intermediate); practice without failure; contextual help; replayable instructions (advanced); voice-over for all text including menus (advanced). [GAG](https://gameaccessibilityguidelines.com/full-list/)

Icons
- Icons should have always-visible text labels, not hover-only, especially for navigation, even familiar icons. [NN/g icon usability](https://www.nngroup.com/articles/icon-usability/)

HUD / action play
- GAG: keep essential temporary information in the player's eye-line; remind players of controls and current objective; make interactivity clear; allow UI resizing; option to hide background movement; option to adjust game speed (basic); avoid button mashing, required holds and required simultaneous actions; difficulty changeable during play; distinct sounds for key events; haptics toggle. [GAG](https://gameaccessibilityguidelines.com/full-list/)

Rewards and results
- Google: reward task completion with visuals, animation and sound. [Google](https://developers.google.com/building-for-kids/designing-engaging-apps)
- Research in a children's math game ("brain points") rewarded effort, strategy and incremental progress rather than ability or correctness alone, linking this to persistence. [O'Rourke et al. 2014](https://grail.cs.washington.edu/wp-content/uploads/2015/08/orourke2014bpa.pdf) (PDF text could not be extracted; relying on search summary, so effect sizes are unverified)

### Inferences
Press and feedback
- Pressed state starts on touch-down within 100 ms: scale to 0.94-0.96 or darken, 80-100 ms; release 120-150 ms ease-out. Activate on release so a slid-off finger cancels.
- Click sound under about 150 ms; distinct sounds for confirm, back, correct, wrong, locked. Never sound alone.
- Screen transitions 200-300 ms; ignore repeat taps during them (up to 500 ms debounce on menu buttons, not on attack buttons).
- Locked or disabled item: still respond (small shake plus "how to unlock").
- Provide reduced-motion/screen-shake-off setting.

Navigation
- At most 3 steps from launch to playing: Title (big "Continue/Play") -> Timeline -> Briefing -> Battle.
- Back in the same corner (top-left) with arrow plus label on every screen; one route to each place; pause reachable in one tap, with Resume, Retry, Settings, Exit; confirm only on actions that lose progress.
- Cognitive load: one primary button per screen; about 3-5 choices at once; teach one new mechanic per episode by doing; briefing of 2-3 short cards, skippable and replayable.

HUD
- Persistent items 3-5 only: health/morale, current objective (one line), pause, action buttons with cooldown shown, minimap if needed.
- Status top corners, controls bottom corners, centre clear; urgent warnings near the action, with icon plus text plus sound.
- Encode friend/foe by shape or icon as well as colour.
- Never pop a reading task or long text while enemies are active; pause the game.

Timeline / level select
- Chronological horizontal strip, large cards (about 280x320 canvas px or more) showing year, short name, picture, stars and lock state with icon plus label.
- Auto-scroll to the next unplayed episode; show a partial next card as a scroll cue and also give arrow buttons (do not rely on swipe or drag alone).
- Group by era; selecting a card shows one "Play" button.

Results / reward
- Order: outcome headline -> 1-3 stars with the criterion for each written out -> one history fact learned -> one big "Next" button, smaller "Retry" and "Timeline".
- Reward animation 1-2 s total, skippable by tap (longer than UI motion is acceptable for celebration, but never blocking).
- Defeat: neutral-positive wording, say what improved and one tip, make "Try again" the primary button. Praise effort and strategy ("good use of the forest ambush"), not talent.
- Avoid pressure mechanics (streak loss, countdown offers); this is judgment, not researched here.

### Gaps
- No authoritative guideline found specifically for level-select, timeline or result screens for children; those rules are design judgment built on the general sources.
- No sourced numbers for UI sound length or volume.
- Child-privacy and dark-pattern rules (COPPA, UK Age Appropriate Design Code) were outside this scope and not researched.
- 12-14 year olds: little age-specific guidance retrieved; NN/g's bands stop at 12. Avoid a babyish tone for this group (NN/g notes children reject content aimed even one grade off: [NN/g](https://www.nngroup.com/articles/childrens-websites-usability-issues/)).
