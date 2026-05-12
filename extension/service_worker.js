const HOST_NAME = "com.chrome2airplay.host";

chrome.action.onClicked.addListener(() => {
  openActiveTabInAirplayHelper().catch((error) => console.error(error));
});

chrome.commands.onCommand.addListener((command) => {
  if (command === "send-to-airplay") {
    openActiveTabInAirplayHelper().catch((error) => console.error(error));
  }
});

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (message?.type !== "send-to-airplay") {
    return false;
  }

  openActiveTabInAirplayHelper()
    .then((detail) => sendResponse({ ok: true, detail }))
    .catch((error) => sendResponse({ ok: false, error: error.message }));

  return true;
});

async function openActiveTabInAirplayHelper() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (!tab?.url) {
    throw new Error("No active tab found.");
  }

  const response = await chrome.runtime.sendNativeMessage(HOST_NAME, {
    action: "openPage",
    pageUrl: tab.url,
    title: tab.title || "Chrome2Airplay"
  });

  if (!response?.ok) {
    throw new Error(response?.error || "Native helper did not accept the request.");
  }

  await pauseVideosInTab(tab.id).catch((error) => console.warn(error));

  return response.detail || "Opened AirPlay helper.";
}

async function pauseVideosInTab(tabId) {
  await chrome.scripting.executeScript({
    target: { tabId, allFrames: true },
    func: () => {
      const videos = [...document.querySelectorAll("video")]
        .sort((a, b) => {
          const aPlaying = a.paused ? 0 : 1;
          const bPlaying = b.paused ? 0 : 1;
          if (aPlaying !== bPlaying) return bPlaying - aPlaying;
          return (b.offsetWidth * b.offsetHeight) - (a.offsetWidth * a.offsetHeight);
        });

      for (const video of videos) {
        video.pause();
      }

      return videos.length;
    }
  });
}
