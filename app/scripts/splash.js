// Run under macOS JavaScript for Automation. AppKit keeps drawing while Node and Godot are busy.
ObjC.import('AppKit')
ObjC.bindFunction('getppid', ['int', []])
const env = $.NSProcessInfo.processInfo.environment
const file = env.objectForKey('PEEKPAL_PROGRESS')
const owner = Number(ObjC.unwrap(env.objectForKey('PEEKPAL_OWNER')))
const app = $.NSApplication.sharedApplication
app.setActivationPolicy(1)
const rect = $.NSMakeRect
const win = $.NSWindow.alloc.initWithContentRectStyleMaskBackingDefer(rect(0, 0, 420, 132), 0, 2, false)
win.backgroundColor = $.NSColor.colorWithSRGBRedGreenBlueAlpha(0.06, 0.13, 0.21, 1)
win.level = $.NSFloatingWindowLevel
win.ignoresMouseEvents = true
const icon = $.NSImageView.alloc.initWithFrame(rect(18, 31, 76, 76))
icon.image = $.NSImage.alloc.initWithContentsOfFile(env.objectForKey('PEEKPAL_ICON'))
win.contentView.addSubview(icon)
function label(text, y, size) {
  const field = $.NSTextField.labelWithString(text)
  field.frame = rect(110, y, 300, size + 8)
  field.font = size > 16 ? $.NSFont.boldSystemFontOfSize(size) : $.NSFont.systemFontOfSize(size)
  field.textColor = $.NSColor.whiteColor
  win.contentView.addSubview(field)
  return field
}
label('PeekPal', 75, 23)
const status = label('', 47, 14)
const bar = $.NSProgressIndicator.alloc.initWithFrame(rect(110, 24, 280, 12))
bar.indeterminate = true
win.contentView.addSubview(bar)
bar.startAnimation(null)
win.center
let previous = ''
while ($.getppid() === owner && $.NSFileManager.defaultManager.fileExistsAtPath(file)) {
  const text = ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(file, $.NSUTF8StringEncoding, null))
  if (text && text !== previous) {
    status.stringValue = text
    if (!previous) win.orderFrontRegardless
    previous = text
    win.display
    console.log(text)
  }
  $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.08))
}
win.orderOut(null)
