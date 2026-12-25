/* global weechat, XMLHttpRequest */
/* exported loadCmt */
// WeeChat resolves the named callback from hook_command, not a static JS call.
weechat.register('RedbrickCmt', 'butlerx', '1.0', 'GPL3', 'Redbrick Committee script', '', '');
weechat.hook_command('cmt', 'printcmt', '', '', '', 'loadCmt', '');

function loadCmt() {
  const request = new XMLHttpRequest();
  request.open('GET', 'https://www.redbrick.dcu.ie/api/committee', true);
  request.onreadystatechange = () => {
    if (request.readyState === XMLHttpRequest.DONE && request.status === 200) {
      try {
        const committee = JSON.parse(request.responseText);
        const list = committee.map(({ nick }) => nick).join(', ');
        weechat.prnt(weechat.current_buffer(), list);
      } catch (error) {
        weechat.prnt(
          weechat.current_buffer(),
          `Unable to read committee response: ${error.message}`,
        );
      }
    }
  };
  request.send();
  return weechat.WEECHAT_RC_OK;
}
