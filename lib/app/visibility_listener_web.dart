import 'dart:html' as html;

void registerVisibilityListener(void Function() onHidden) {
  html.document.onVisibilityChange.listen((_) {
    if (html.document.hidden == true) {
      onHidden();
    }
  });
}
