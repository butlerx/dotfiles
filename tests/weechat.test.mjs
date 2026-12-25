import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import process from 'node:process';
import { URL } from 'node:url';
import vm from 'node:vm';

const requests = [];
const printed = [];
const commands = [];
class Request {
  static DONE = 4;
  constructor() {
    requests.push(this);
  }
  open(method, url, asynchronous) {
    Object.assign(this, { method, url, asynchronous });
  }
  send() {
    this.sent = true;
  }
}
const context = {
  XMLHttpRequest: Request,
  weechat: {
    register() {
      return true;
    },
    hook_command: (...args) => commands.push(args),
    current_buffer: () => 'test-buffer',
    prnt: (buffer, text) => printed.push({ buffer, text }),
    WEECHAT_RC_OK: 0,
  },
};
vm.runInNewContext(
  readFileSync(new URL('../weechat/javascript/cmt.js', import.meta.url), 'utf8'),
  context,
);
assert.equal(commands[0][5], 'loadCmt');
assert.equal(context.loadCmt(), 0);
const request = requests.at(-1);
assert.equal(request.method, 'GET');
assert.equal(request.asynchronous, true);
assert.equal(request.sent, true);
Object.assign(request, {
  readyState: Request.DONE,
  status: 200,
  responseText: '[{"nick":"alice"},{"nick":"bob"}]',
});
request.onreadystatechange();
assert.deepEqual(printed[0], { buffer: 'test-buffer', text: 'alice, bob' });
request.responseText = 'invalid JSON';
request.onreadystatechange();
assert.match(printed.at(-1).text, /Unable to read committee response/);
const count = printed.length;
request.status = 503;
request.onreadystatechange();
assert.equal(printed.length, count);
process.stdout.write(
  'PASS: WeeChat committee callback, JSON errors and asynchronous response handling\n',
);
