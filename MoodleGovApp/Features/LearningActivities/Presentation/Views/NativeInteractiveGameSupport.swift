import SwiftUI
import Combine
import WebKit

@MainActor
final class NativeGameModalBridge: ObservableObject {
    @Published var modal: NativeGameModalState?
    private weak var webView: WKWebView?

    func attach(webView: WKWebView) {
        self.webView = webView
    }

    func present(_ modal: NativeGameModalState) {
        self.modal = modal
    }

    func answer(_ answerId: String) {
        let escaped = answerId
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
        webView?.evaluateJavaScript("window.__nativeSubmitGameAnswer && window.__nativeSubmitGameAnswer('\(escaped)');")
        modal = nil
    }

    func dismiss() {
        webView?.evaluateJavaScript("window.__nativeDismissGameModal && window.__nativeDismissGameModal();")
        modal = nil
    }
}

struct NativeGameModalButton: Equatable, Identifiable {
    let id: String
    let label: String
}

struct NativeGameModalState: Equatable {
    let modalId: String
    let title: String
    let question: String
    let subtitle: String?
    let buttons: [NativeGameModalButton]
}

struct NativeGameModalOverlay: View {
    let modal: NativeGameModalState
    let onSelect: (String) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()

            VStack(alignment: .trailing, spacing: 14) {
                if !modal.title.isEmpty {
                    Text(modal.title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(SPAColor.gold)
                        .clipShape(Capsule())
                }

                Text(modal.question)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                if let subtitle = modal.subtitle?.nilIfEmpty {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(SPAColor.textSecondary)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                HStack(spacing: 12) {
                    ForEach(modal.buttons) { button in
                        Button {
                            onSelect(button.id)
                        } label: {
                            Text(button.label)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(buttonBackground(for: button))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(22)
            .frame(maxWidth: 420)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: .black.opacity(0.22), radius: 24, x: 0, y: 10)
            .padding(.horizontal, 24)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
        .zIndex(50)
    }

    private func buttonBackground(for button: NativeGameModalButton) -> Color {
        switch button.id {
        case "true", "yes", "correct":
            return Color(hex: "#059669")
        case "false", "no", "wrong":
            return Color(hex: "#DC2626")
        default:
            return SPAColor.gold
        }
    }
}

enum NativeInteractiveGameBridge {
    static let enhancementScript = #"""
    (function () {
      function textOf(el) {
        return el ? String(el.textContent || '').trim() : '';
      }

      function moveNodeBefore(node, reference) {
        if (!node || !reference || !reference.parentNode) return;
        reference.parentNode.insertBefore(node, reference);
      }

      function createControlDeck(className) {
        var deck = document.createElement('div');
        deck.className = className || 'native-game-control-deck';
        return deck;
      }

      function moveChildrenIntoDeck(deck, source) {
        if (!deck || !source) return;
        while (source.firstChild) {
          deck.appendChild(source.firstChild);
        }
        source.remove();
      }

      function appendDeckBefore(deck, reference) {
        if (!deck || !reference || !reference.parentNode) return;
        if (deck.childElementCount > 0) {
          reference.parentNode.insertBefore(deck, reference);
        }
      }

      window.__nativeEnhanceGameLayout = function () {
        try {
          var psa = document.getElementById('psa-sl-canvas-game-01');
          if (psa && psa.dataset.nativeLayout !== '1') {
            var canvas = psa.querySelector('canvas');
            var boardBox = canvas ? canvas.parentElement : null;
            var area = boardBox ? boardBox.parentElement : null;
            var toolbar = psa.querySelector('.native-game-control-deck');
            var stats = psa.querySelector('.native-game-stats-row');
            var footer = psa.lastElementChild;

            if (!toolbar) {
              Array.prototype.forEach.call(psa.children, function (child) {
                if (child === psa.firstElementChild || child === area || child === footer) return;
                if (child.querySelector('button') && textOf(child).indexOf('الموقع الحالي') < 0) {
                  toolbar = child;
                } else if (!stats && textOf(child).indexOf('الموقع الحالي') >= 0) {
                  stats = child;
                }
              });
            }

            if (stats) stats.classList.add('native-game-stats-row');

            if (toolbar && boardBox) {
              toolbar.classList.add('native-game-control-deck');
              moveNodeBefore(toolbar, boardBox);
            }

            if (area) {
              area.querySelectorAll('div').forEach(function (panel) {
                if (panel !== boardBox && !panel.contains(boardBox) && panel.querySelector('[data-id="history"], [data-id="message"]')) {
                  panel.classList.add('native-game-hide-on-mobile');
                }
              });
            }

            if (footer && textOf(footer).indexOf('آخر تحديث') >= 0) {
              footer.classList.add('native-game-hide-on-mobile');
            }

            psa.querySelectorAll('div').forEach(function (node) {
              if (textOf(node) === 'نسخة Moodle Canvas') {
                node.classList.add('native-game-hide-on-mobile');
              }
            });

            psa.dataset.nativeLayout = '1';
          }

          var ms = document.getElementById('moodleSnakeStrategyGame');
          if (ms && ms.dataset.nativeLayout !== '1') {
            var body = ms.querySelector('.ms-body');
            var game = ms.querySelector('.ms-game-card');
            var side = ms.querySelector('.ms-side-card');
            var header = ms.querySelector('.ms-header');
            var headerActions = ms.querySelector('.ms-header .ms-actions');
            var scoreActions = ms.querySelector('.ms-scorebar .ms-actions');
            var scorebar = ms.querySelector('.ms-scorebar');
            var canvasFrame = ms.querySelector('.ms-canvas-frame');
            var canvasArea = ms.querySelector('.ms-canvas-area');
            var hint = ms.querySelector('.ms-hint');
            var boardAnchor = canvasArea || canvasFrame;

            if (body) {
              body.style.display = 'flex';
              body.style.flexDirection = 'column';
              body.style.gap = '12px';
            }

            if (header) header.classList.add('native-game-compact-header');
            if (scorebar) scorebar.classList.add('native-game-stats-row');
            if (hint) hint.classList.add('native-game-hide-on-mobile');

            if (game && boardAnchor) {
              var deck = createControlDeck('native-game-control-deck');

              if (headerActions) {
                headerActions.classList.add('native-game-actions-strip');
                moveChildrenIntoDeck(deck, headerActions);
              }

              if (scoreActions) {
                scoreActions.classList.add('native-game-actions-strip');
                moveChildrenIntoDeck(deck, scoreActions);
              }

              if (side) {
                side.querySelectorAll('.ms-panel').forEach(function (panel) {
                  var title = textOf(panel.querySelector('h3'));
                  if (title.indexOf('قواعد') >= 0 || title.indexOf('الإعدادات') >= 0) {
                    panel.querySelectorAll('label, select, ul, h3, h6, li').forEach(function (el) {
                      el.classList.add('native-game-hide-on-mobile');
                    });
                  }
                });

                var pad = side.querySelector('.ms-control-pad');
                var buttonRow = side.querySelector('.ms-button-row');
                if (pad) {
                  pad.classList.add('native-game-dpad');
                  deck.appendChild(pad);
                }
                if (buttonRow) {
                  buttonRow.classList.add('native-game-actions-strip');
                  deck.appendChild(buttonRow);
                }

                side.classList.add('native-game-hide-on-mobile');
              }

              appendDeckBefore(deck, boardAnchor);
            }

            ms.dataset.nativeLayout = '1';
          }

          document.querySelectorAll('[data-ms-game], [id*="game"]').forEach(function (root) {
            if (root.id === 'moodleSnakeStrategyGame' || root.id === 'psa-sl-canvas-game-01') return;
            var canvas = root.querySelector('canvas');
            var toolbar = root.querySelector('.ms-actions, [class*="toolbar"], [class*="controls"]');
            if (!canvas || !toolbar || toolbar.classList.contains('native-game-control-deck')) return;
            var boardWrap = canvas.closest('.ms-canvas-frame, .ms-canvas-area, .ms-game-card, div') || canvas.parentElement;
            if (!boardWrap) return;
            toolbar.classList.add('native-game-control-deck');
            moveNodeBefore(toolbar, boardWrap);
          });
        } catch (_) {}
        if (window.__nativeReportHeight) window.__nativeReportHeight();
      };

      function buttonPayloads(modal) {
        var buttons = Array.prototype.slice.call(modal.querySelectorAll('button'));
        return buttons.map(function (btn, index) {
          var answer = btn.getAttribute('data-answer')
            || btn.getAttribute('data-floating-answer')
            || (index === 0 ? 'true' : 'false');
          return {
            id: String(answer),
            label: textOf(btn) || (index === 0 ? 'صح' : 'خطأ')
          };
        }).filter(function (item) { return item.label; });
      }

      function extractModal(modal, modalId) {
        var question = textOf(modal.querySelector('[data-id="modalQ"]'))
          || textOf(modal.querySelector('[data-role="questionText"]'))
          || textOf(modal.querySelector('h3'))
          || textOf(modal.querySelector('[role="dialog"] h3'))
          || 'السؤال';

        var title = textOf(modal.querySelector('[data-id="modalCat"]'))
          || textOf(modal.querySelector('.ms-small-title'))
          || textOf(modal.querySelector('strong'))
          || 'سؤال الحركة';

        var subtitle = textOf(modal.querySelector('[data-id="modalMove"]'))
          || textOf(modal.querySelector('p'));

        return {
          modalId: modalId,
          title: title,
          question: question,
          subtitle: subtitle,
          buttons: buttonPayloads(modal)
        };
      }

      function isModalVisible(modal) {
        if (!modal) return false;
        var style = window.getComputedStyle(modal);
        if (style.display === 'none' || style.visibility === 'hidden' || style.opacity === '0') return false;
        return modal.classList.contains('is-visible') || style.display === 'flex' || modal.offsetParent !== null;
      }

      function postModal(modal, modalId) {
        if (!window.webkit || !window.webkit.messageHandlers || !window.webkit.messageHandlers.nativeGameModal) return;
        if (window.__nativeModalActive) return;
        window.__nativeModalActive = true;
        modal.setAttribute('data-native-modal-hidden', '1');
        modal.style.visibility = 'hidden';
        modal.style.pointerEvents = 'none';
        window.webkit.messageHandlers.nativeGameModal.postMessage(extractModal(modal, modalId));
      }

      function hookModal(modal, modalId) {
        if (!modal || modal.__nativeModalHooked) return;
        modal.__nativeModalHooked = true;

        var observer = new MutationObserver(function () {
          if (modal.getAttribute('data-native-modal-hidden') === '1') return;
          if (isModalVisible(modal)) postModal(modal, modalId);
        });

        observer.observe(modal, {
          attributes: true,
          attributeFilter: ['style', 'class', 'aria-hidden']
        });
      }

      window.__nativeHookGameModals = function () {
        var selectors = [
          '#psa-sl-canvas-modal-01',
          '[data-role="floatingQuizModal"]',
          '.ms-quiz-modal',
          '[role="dialog"][aria-modal="true"]'
        ];

        selectors.forEach(function (selector) {
          document.querySelectorAll(selector).forEach(function (modal, index) {
            hookModal(modal, selector + ':' + index);
          });
        });
      };

      if (!window.__nativeModalBodyObserver) {
        window.__nativeModalBodyObserver = new MutationObserver(function () {
          window.__nativeHookGameModals && window.__nativeHookGameModals();
        });
        window.__nativeModalBodyObserver.observe(document.body, {
          childList: true,
          subtree: true
        });
      }

      window.__nativeSubmitGameAnswer = function (answerId) {
        var modals = document.querySelectorAll('[data-native-modal-hidden="1"]');
        modals.forEach(function (modal) {
          var buttons = Array.prototype.slice.call(modal.querySelectorAll('button'));
          var match = buttons.find(function (btn) {
            return btn.getAttribute('data-answer') === answerId
              || btn.getAttribute('data-floating-answer') === answerId;
          });

          if (match) {
            match.click();
            return;
          }

          if (answerId === 'true' && buttons[0]) buttons[0].click();
          if (answerId === 'false' && buttons[1]) buttons[1].click();
        });

        document.querySelectorAll('[data-native-modal-hidden="1"]').forEach(function (modal) {
          modal.removeAttribute('data-native-modal-hidden');
          modal.style.visibility = '';
          modal.style.pointerEvents = '';
        });
        window.__nativeModalActive = false;
      };

      window.__nativeDismissGameModal = function () {
        document.querySelectorAll('[data-native-modal-hidden="1"]').forEach(function (modal) {
          modal.removeAttribute('data-native-modal-hidden');
          modal.style.visibility = '';
          modal.style.pointerEvents = '';
          modal.style.display = 'none';
          modal.classList.remove('is-visible');
        });
        window.__nativeModalActive = false;
      };
    })();
    """#
}
