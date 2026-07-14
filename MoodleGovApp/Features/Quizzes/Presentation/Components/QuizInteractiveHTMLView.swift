import Foundation
import SwiftUI
import Combine
import WebKit

struct QuizInteractiveHTMLView: UIViewRepresentable {
    let html: String
    let readOnly: Bool
    let onAnswersChanged: ([String: String]) -> Void
    let onHeightChanged: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onAnswersChanged: onAnswersChanged, onHeightChanged: onHeightChanged)
    }

    func makeUIView(context: Context) -> WKWebView {
        let content = WKUserContentController()
        content.add(context.coordinator, name: "quizBridge")

        let config = WKWebViewConfiguration()
        config.userContentController = content

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.alwaysBounceVertical = false
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.loadHTMLString(wrappedHTML, baseURL: nil)

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onAnswersChanged = onAnswersChanged
        context.coordinator.onHeightChanged = onHeightChanged
    }

    private var wrappedHTML: String {
        let disabledJS = readOnly
        ? "document.querySelectorAll('input,select,textarea,button').forEach(function(e){e.disabled=true;});"
        : ""

        return #"""
        <!doctype html>
        <html dir="rtl" lang="ar">
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
        <style>
        * {
          box-sizing: border-box;
          -webkit-tap-highlight-color: transparent;
        }

        html,
        body {
          margin: 0;
          padding: 0;
          width: 100%;
          background: transparent;
          font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Tahoma, Arial, sans-serif;
          color: #303030;
          direction: rtl;
          text-align: right;
          font-size: 18px;
          line-height: 1.65;
          overflow: hidden;
        }

        body {
          padding: 0;
        }

        p {
          margin: 0 0 8px;
        }

        .formulation,
        .que,
        .content,
        .ablock,
        .answer {
          max-width: 100%;
        }

        .formulation {
          margin: 0;
          padding: 16px 14px 18px;
          background: #edf1f7;
          border: 1px solid #b7c9dc;
          border-radius: 3px;
          overflow: visible;
        }

        .info {
          display: none !important;
        }

        .qtext {
          margin: 0 auto 14px;
          color: #333;
          font-size: 18px;
          font-weight: 400;
          line-height: 1.65;
          text-align: center;
          max-width: 100%;
        }

        .qtext p,
        .qtext div {
          text-align: center;
        }

        .qtext br {
          line-height: 1.2;
        }

        .questionflag,
        .questionflagimage,
        .state,
        .grade,
        .no,
        .prompt,
        .validationerror,
        .im-controls,
        .submitbtns,
        .im-controls,
        .specificfeedback,
        .generalfeedback,
        .outcome,
        .comment,
        .history {
          display: none !important;
        }

        .accesshide,
        .visually-hidden,
        h4.accesshide,
        legend,
        label.accesshide {
          position: absolute !important;
          width: 1px !important;
          height: 1px !important;
          padding: 0 !important;
          margin: -1px !important;
          overflow: hidden !important;
          clip: rect(0,0,0,0) !important;
          white-space: nowrap !important;
          border: 0 !important;
        }

        input[type="hidden"],
        .d-none,
        .hidden,
        .dd-original,
        .dragitems,
        .dropzones,
        .markertexts {
          display: none !important;
        }

        select,
        input[type="text"],
        textarea {
          display: inline-block !important;
          vertical-align: middle !important;
          min-width: 116px;
          max-width: 154px;
          height: 34px;
          margin: 2px 4px;
          padding: 3px 10px;
          border: 1px solid #202020;
          border-radius: 2px;
          background: #fff;
          color: #333;
          font-size: 15px;
          line-height: 1.2;
          text-align: center;
          box-shadow: none;
          -webkit-appearance: menulist;
          appearance: auto;
        }

        textarea {
          width: 100%;
          max-width: 100%;
          min-height: 84px;
          text-align: right;
          resize: vertical;
        }

        .answer .r0,
        .answer .r1 {
          display: flex;
          align-items: flex-start;
          gap: 9px;
          padding: 10px 12px;
          margin: 8px 0;
          background: #fff;
          border: 1px solid #d9d9d9;
          border-radius: 6px;
        }

        .answer input[type="radio"],
        .answer input[type="checkbox"] {
          width: 18px;
          height: 18px;
          margin-top: 5px;
          accent-color: #c99a00;
        }

        .answer label {
          flex: 1;
          color: #333;
          font-size: 16px;
          line-height: 1.5;
        }

        .answercontainer,
        .draghomes,
        .draggrouphomes1,
        .draghomes.readonly {
          display: flex !important;
          flex-wrap: wrap;
          gap: 4px;
          align-items: center;
          justify-content: center;
          margin: 12px auto 0;
          padding: 0;
          background: transparent !important;
          border: 0 !important;
          border-radius: 0 !important;
        }

        .draghome,
        .marker,
        .dragitems .dragitem,
        .draggrouphomes1 span {
          display: inline-flex !important;
          align-items: center;
          justify-content: center;
          min-width: 92px;
          min-height: 32px;
          margin: 0;
          padding: 4px 10px;
          background: #fff !important;
          border: 1px solid #222 !important;
          color: #5b6470 !important;
          border-radius: 0 !important;
          font-size: 15px;
          font-weight: 400;
          line-height: 1.25;
          box-shadow: none !important;
          cursor: pointer;
          overflow: hidden;
          text-overflow: ellipsis;
          position: relative;
          white-space: nowrap;
          text-align: center;
        }

        .draghome.selected,
        .marker.selected,
        .dragitems .dragitem.selected,
        .draggrouphomes1 span.selected {
          background: #e8e8e8 !important;
          color: #111 !important;
          border-color: #111 !important;
          outline: 2px solid #c99a00;
          outline-offset: 1px;
        }

        .draghome img,
        .marker img,
        .dragitems .dragitem img,
        .draggrouphomes1 span img {
          width: 16px !important;
          height: 16px !important;
          min-width: 16px !important;
          max-width: 16px !important;
          object-fit: contain !important;
          vertical-align: middle !important;
          margin-inline-start: 4px;
        }

        .qtext span.drop,
        span.drop {
          display: inline-flex !important;
          align-items: center;
          justify-content: center;
          min-width: 100px;
          min-height: 34px;
          padding: 3px 8px;
          margin: 2px 4px;
          background: #fff;
          border: 1px solid #222;
          border-radius: 0;
          color: #4b5563;
          vertical-align: middle;
          font-size: 15px;
          line-height: 1.2;
          text-align: center;
        }

        .qtext span.drop.filled,
        span.drop.filled {
          background: #fff;
          border-color: #222;
          color: #333;
        }

        .ddwtos .qtext {
          text-align: center;
        }

        .ddwtos .draghome {
          min-width: 98px;
        }

        .ddarea {
          position: relative;
          width: 100%;
          overflow: visible;
        }

        .droparea {
          position: relative;
          width: 100%;
        }

        .dropbackground {
          width: 100%;
          max-width: 100%;
          height: auto;
          border-radius: 8px;
          display: block;
        }

        .placed-marker {
          position: absolute !important;
          z-index: 10;
          transform: translate(-50%, -50%);
          pointer-events: none;
          max-width: 130px;
          min-width: auto !important;
          min-height: 24px !important;
          font-size: 12px !important;
          padding: 3px 7px !important;
        }

        img {
          max-width: 100%;
          height: auto;
        }

        table {
          width: 100%;
          border-collapse: collapse;
        }

        .no-overflow,
        .visual-scroll-x {
          overflow-x: auto;
          -webkit-overflow-scrolling: touch;
        }
        </style>
        </head>

        <body>
        <div class="mobile-question-shell">
        \#(html)
        </div>

        <script>
        (function(){
          var selected = null;
          var heightTimer = null;

          function postMessage(payload) {
            try {
              window.webkit.messageHandlers.quizBridge.postMessage(payload);
            } catch (e) {}
          }

          function reportHeight() {
            clearTimeout(heightTimer);
            heightTimer = setTimeout(function() {
              var body = document.body || {};
              var doc = document.documentElement || {};
              var h = Math.max(
                body.scrollHeight || 0,
                body.offsetHeight || 0,
                doc.clientHeight || 0,
                doc.scrollHeight || 0,
                doc.offsetHeight || 0
              );
              postMessage({"__height": Math.ceil(h + 2)});
            }, 60);
          }

          function cleanText(el) {
            return (el.innerText || el.textContent || '').trim();
          }

          function classChoiceNumber(el) {
            var parts = (el.className || '').toString().split(' ');
            for (var i = 0; i < parts.length; i++) {
              var match = parts[i].match(/choice([0-9]+)/);
              if (match) return match[1];
            }
            return '';
          }

          function classPlaceNumber(el) {
            var parts = (el.className || '').toString().split(' ');
            for (var i = 0; i < parts.length; i++) {
              var match = parts[i].match(/place([0-9]+)/);
              if (match) return match[1];
            }
            return '';
          }

          function extract() {
            var out = {};

            document.querySelectorAll('input,textarea,select').forEach(function(el) {
              if (!el.name) return;

              var lowerName = el.name.toLowerCase();
              if (lowerName.indexOf('flagged') >= 0) return;
              if (lowerName.indexOf('sequencecheck') >= 0) return;

              if ((el.type === 'radio' || el.type === 'checkbox') && !el.checked) return;

              out[el.name] = el.value || '';
            });

            postMessage(out);
            reportHeight();
          }

          function clearSelected() {
            document.querySelectorAll('.selected').forEach(function(el) {
              el.classList.remove('selected');
            });
          }

          function selectItem(el) {
            clearSelected();
            selected = el;
            el.classList.add('selected');
            reportHeight();
          }

          document.querySelectorAll('.dd-original,.dragitems,.dropzones,.markertexts').forEach(function(el) {
            el.style.display = 'none';
          });

          document.querySelectorAll('.draghome,.marker').forEach(function(el) {
            el.setAttribute('draggable', 'true');

            el.addEventListener('click', function(e) {
              e.preventDefault();
              e.stopPropagation();
              selectItem(el);
            });

            el.addEventListener('touchend', function(e) {
              e.preventDefault();
              e.stopPropagation();
              selectItem(el);
            }, { passive: false });
          });

          function setupDDWTOS() {
            document.querySelectorAll('.ddwtos .qtext span.drop').forEach(function(drop) {
              var placeNo = classPlaceNumber(drop);
              var input = document.querySelector('.ddwtos input.placeinput.place' + placeNo);

              if (input && input.value && input.value !== '0') {
                var saved = document.querySelector('.ddwtos .draghome.choice' + input.value);
                if (saved) {
                  drop.textContent = cleanText(saved);
                  drop.classList.add('filled');
                }
              }

              function fillDrop(e) {
                if (!selected || !selected.classList.contains('draghome')) return;

                e.preventDefault();
                e.stopPropagation();

                var choiceNo = classChoiceNumber(selected);
                if (!choiceNo || !input) return;

                input.value = choiceNo;
                drop.textContent = cleanText(selected);
                drop.classList.add('filled');

                clearSelected();
                selected = null;
                extract();
              }

              drop.addEventListener('click', fillDrop);
              drop.addEventListener('touchend', fillDrop, { passive: false });
            });
          }

          function pointFromEvent(e) {
            var target = e.changedTouches && e.changedTouches.length ? e.changedTouches[0] : e;
            return {
              x: target.clientX,
              y: target.clientY
            };
          }

          function setupDDMarker() {
            var root = document.querySelector('.ddmarker');
            if (!root) return;

            var area = root.querySelector('.droparea');
            var img = root.querySelector('img.dropbackground');
            if (!area || !img) return;

            function hiddenInputFor(choiceNo) {
              return root.querySelector('.ddform input.choices.choice' + choiceNo);
            }

            function drawMarker(choiceNo, x, y) {
              var old = area.querySelector('.placed-marker.choice' + choiceNo);
              if (old) old.remove();

              var original = root.querySelector('.draghomes .marker.choice' + choiceNo);
              if (!original) return;

              var chip = original.cloneNode(true);
              chip.classList.add('placed-marker');
              chip.classList.remove('selected');

              var naturalW = img.naturalWidth || img.width || 1;
              var naturalH = img.naturalHeight || img.height || 1;

              chip.style.left = ((x / naturalW) * 100) + '%';
              chip.style.top = ((y / naturalH) * 100) + '%';

              area.appendChild(chip);
              reportHeight();
            }

            function renderSavedMarkers() {
              root.querySelectorAll('.ddform input.choices').forEach(function(input) {
                if (!input.value || input.value.indexOf(',') < 0) return;

                var choiceNo = classChoiceNumber(input);
                var parts = input.value.split(',');
                var x = parseFloat(parts[0]);
                var y = parseFloat(parts[1]);

                if (!isNaN(x) && !isNaN(y)) {
                  drawMarker(choiceNo, x, y);
                }
              });
              reportHeight();
            }

            function placeMarker(e) {
              if (!selected || !selected.classList.contains('marker')) return;

              e.preventDefault();
              e.stopPropagation();

              var choiceNo = classChoiceNumber(selected);
              var input = hiddenInputFor(choiceNo);
              if (!input) return;

              var point = pointFromEvent(e);
              var rect = img.getBoundingClientRect();

              var relativeX = point.x - rect.left;
              var relativeY = point.y - rect.top;

              if (relativeX < 0 || relativeY < 0 || relativeX > rect.width || relativeY > rect.height) {
                return;
              }

              var naturalW = img.naturalWidth || rect.width;
              var naturalH = img.naturalHeight || rect.height;

              var x = (relativeX / rect.width) * naturalW;
              var y = (relativeY / rect.height) * naturalH;

              input.value = x + ',' + y;
              drawMarker(choiceNo, x, y);

              clearSelected();
              selected = null;
              extract();
            }

            img.addEventListener('click', placeMarker);
            img.addEventListener('touchend', placeMarker, { passive: false });

            if (img.complete) {
              renderSavedMarkers();
            } else {
              img.onload = renderSavedMarkers;
            }
          }

          setupDDWTOS();
          setupDDMarker();

          document.addEventListener('change', extract, true);
          document.addEventListener('input', extract, true);

          window.addEventListener('load', function() {
            reportHeight();
            setTimeout(reportHeight, 250);
            setTimeout(reportHeight, 800);
          });

          document.querySelectorAll('img').forEach(function(img) {
            if (!img.complete) img.addEventListener('load', reportHeight);
          });

          \#(disabledJS)

          setTimeout(extract, 250);
          setTimeout(reportHeight, 600);
        })();
        </script>
        </body>
        </html>
        """#
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onAnswersChanged: ([String: String]) -> Void
        var onHeightChanged: (CGFloat) -> Void

        init(
            onAnswersChanged: @escaping ([String: String]) -> Void,
            onHeightChanged: @escaping (CGFloat) -> Void
        ) {
            self.onAnswersChanged = onAnswersChanged
            self.onHeightChanged = onHeightChanged
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            if let dict = message.body as? [String: Any] {
                if let height = dict["__height"] as? Double {
                    DispatchQueue.main.async { [onHeightChanged] in
                        onHeightChanged(CGFloat(height))
                    }
                    return
                }

                var answers: [String: String] = [:]
                for (key, value) in dict where !key.lowercased().contains("sequencecheck") && !key.lowercased().contains("flagged") {
                    if let stringValue = value as? String {
                        answers[key] = stringValue
                    } else if let numberValue = value as? NSNumber {
                        answers[key] = numberValue.stringValue
                    }
                }

                if !answers.isEmpty {
                    DispatchQueue.main.async { [onAnswersChanged] in
                        onAnswersChanged(answers)
                    }
                }
            } else if let dict = message.body as? [String: String] {
                DispatchQueue.main.async { [onAnswersChanged] in
                    onAnswersChanged(dict)
                }
            }
        }
    }
}
