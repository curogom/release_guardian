{{flutter_js}}
{{flutter_build_config}}

window.addEventListener('flutter-first-frame', () => {
  document.getElementById('startup')?.remove();
}, { once: true });

function showStartupError() {
  const status = document.getElementById('startup-status');
  if (status) status.textContent = '전장을 열 수 없어요. 페이지를 새로고침해 주세요.';
}

_flutter.loader.load({
  onEntrypointLoaded: async (initializer) => {
    try {
      const app = await initializer.initializeEngine();
      await app.runApp();
    } catch (error) {
      showStartupError();
      console.error(error);
    }
  },
}).catch((error) => {
  showStartupError();
  console.error(error);
});
