#
# Copyright (C) 2026 Dan Brown
# SPDX-License-Identifier: GPL-3.0-or-later
#
"""Sealed task output (DESIGN 9.2): the format, the dispatcher, and a secondary's registration."""
import base64
import io
import json
import os
import sys
import types
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', 'imageroot', 'pypkg'))

_agent = sys.modules.get('agent') or types.ModuleType('agent')
_agent.SD_INFO, _agent.SD_WARNING, _agent.SD_ERR = '<6>', '<4>', '<3>'
_agent.tasks = getattr(_agent, 'tasks', None) or types.ModuleType('agent.tasks')
sys.modules.setdefault('agent', _agent)
sys.modules.setdefault('agent.tasks', _agent.tasks)

from cryptography.hazmat.primitives import serialization  # noqa: E402
from cryptography.hazmat.primitives.asymmetric import ec, rsa  # noqa: E402

from pdnsmodule import actions, core, nsplatform as ns, sealing  # noqa: E402

SECRET = 'c2VjcmV0LXRzaWcta2V5LWZvci10ZXN0cw=='


def spki(public_key):
    der = public_key.public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    return base64.b64encode(der).decode()


class Format(unittest.TestCase):
    def test_round_trip(self):
        private, public = sealing.new_key_pair()
        payload = {'tsig_secret': SECRET, 'n': [1, 2]}
        sealed = sealing.seal(payload, sealing.load_public_key(public))
        self.assertEqual(set(sealed), {'sealed'})
        self.assertEqual(set(sealed['sealed']), {'key', 'iv', 'data'})
        self.assertNotIn(SECRET, json.dumps(sealed))
        self.assertEqual(sealing.open_sealed(sealed, private), payload)

    def test_bad_keys_are_refused(self):
        small = rsa.generate_private_key(public_exponent=65537, key_size=1024).public_key()
        curve = ec.generate_private_key(ec.SECP256R1()).public_key()
        for text in ('', 'not base64!', base64.b64encode(b'junk').decode(), spki(small), spki(curve)):
            with self.subTest(text=text[:20]), self.assertRaises(core.ActionError) as refused:
                sealing.load_public_key(text)
            self.assertEqual(refused.exception.code, 'invalid_public_key')

    def test_clear_or_tampered_output_does_not_open(self):
        private, public = sealing.new_key_pair()
        other, _ = sealing.new_key_pair()
        sealed = sealing.seal({'a': 1}, sealing.load_public_key(public))
        tampered = json.loads(json.dumps(sealed))
        tampered['sealed']['data'] = base64.b64encode(b'x' * 40).decode()
        for output, key in (({'tsig_secret': SECRET}, private), ([], private), (tampered, private), (sealed, other)):
            with self.subTest(output=str(output)[:30]), self.assertRaises(sealing.NotSealed):
                sealing.open_sealed(output, key)


class Dispatcher(unittest.TestCase):
    def run_action(self, request):
        """The output of run_with, and the request the action saw."""
        seen = []

        def action(req):
            seen.append(dict(req))
            return {'secret': SECRET}

        out = io.StringIO()
        with mock.patch.object(sys, 'stdout', out):
            actions.run_with(action, request, emit=True)
        return json.loads(out.getvalue()), seen

    def test_without_a_key_the_output_is_clear(self):
        output, _ = self.run_action({'id': 'x'})
        self.assertEqual(output, {'secret': SECRET})

    def test_with_a_key_the_output_is_sealed(self):
        private, public = sealing.new_key_pair()
        output, seen = self.run_action({'id': 'x', 'public_key': public})
        self.assertNotIn(SECRET, json.dumps(output))
        self.assertEqual(seen, [{'id': 'x'}])
        self.assertEqual(sealing.open_sealed(output, private), {'secret': SECRET})

    def test_a_null_request_reaches_the_action(self):
        seen = []
        out = io.StringIO()
        with mock.patch.object(sys, 'stdout', out):
            actions.run_with(lambda req: seen.append(req) or {'a': 1}, None, emit=True)
        self.assertEqual((seen, json.loads(out.getvalue())), ([None], {'a': 1}))

    def test_a_bad_key_stops_before_the_action(self):
        out = io.StringIO()
        with mock.patch.object(sys, 'stdout', out), mock.patch.object(actions.agent, 'set_status', create=True), \
                self.assertRaises(SystemExit):
            actions.run_with(mock.Mock(side_effect=AssertionError('ran')), {'public_key': 'junk'}, emit=True)
        self.assertEqual(json.loads(out.getvalue())[0]['error'], 'invalid_public_key')


class Registration(unittest.TestCase):
    PLAIN = {'tsig_key': 'k', 'tsig_secret': SECRET, 'algorithm': 'hmac-sha256', 'catalog': 'c.', 'primary_address': 'a'}

    def register(self, answer):
        """Call _register against a primary that answers each task with answer(data)."""
        calls = []

        def run(agent_id, action, data, extra):
            calls.append(data)
            return answer(data)

        with mock.patch.object(ns.agent.tasks, 'run', side_effect=run, create=True), mock.patch.object(ns, 'log'):
            return ns._register('powerdns1', {'module_id': 'powerdns2'}), calls

    def test_a_current_primary_seals(self):
        def answer(data):
            return {'exit_code': 0, 'output': sealing.seal(self.PLAIN, sealing.load_public_key(data['public_key']))}
        output, calls = self.register(answer)
        self.assertEqual(output, self.PLAIN)
        self.assertEqual(len(calls), 1)

    def test_an_older_primary_is_asked_again_without_a_key(self):
        def answer(data):
            if 'public_key' in data:
                # What the agent writes when the input schema refuses a property
                return {'exit_code': 10, 'output': [{'parameter': '(root)', 'field': '(root)',
                                                     'error': '(root)_additional_property_not_allowed',
                                                     'value': data['public_key']}]}
            return {'exit_code': 0, 'output': self.PLAIN}
        output, calls = self.register(answer)
        self.assertEqual(output, self.PLAIN)
        self.assertEqual([('public_key' in c) for c in calls], [True, False])

    def test_clear_output_after_sending_a_key_is_refused(self):
        with self.assertRaises(core.ActionError) as refused:
            self.register(lambda data: {'exit_code': 0, 'output': self.PLAIN})
        self.assertEqual(refused.exception.code, 'registration_not_sealed')

    def test_other_refusals_are_not_retried(self):
        answer = mock.Mock(return_value={'exit_code': 10, 'error': 'no',
                                         'output': [{'parameter': 'module_id', 'error': 'caller_not_allowed'}]})
        with self.assertRaises(core.ActionError) as refused:
            self.register(answer)
        self.assertEqual(refused.exception.code, 'registration_failed')
        self.assertEqual(answer.call_count, 1)


class Schemas(unittest.TestCase):
    ROOT = os.path.join(os.path.dirname(__file__), '..', '..', 'imageroot', 'actions')
    SEALING = ('get-external-secondary-key', 'add-external-secondary', 'update-external-secondary',
               'register-secondary', 'get-provider-config')

    def test_the_actions_that_return_a_secret_accept_a_key_and_a_sealed_output(self):
        for action in self.SEALING:
            with self.subTest(action=action):
                path = os.path.join(self.ROOT, action, 'validate-input.json')
                if os.path.exists(path):
                    with open(path) as fp:
                        self.assertIn('public_key', json.load(fp)['properties'])
                with open(os.path.join(self.ROOT, action, 'validate-output.json')) as fp:
                    forms = json.load(fp)['oneOf']
                self.assertEqual([f['required'] for f in forms][-1], ['sealed'])


if __name__ == '__main__':
    unittest.main()
