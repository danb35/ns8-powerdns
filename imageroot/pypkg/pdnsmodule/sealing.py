#
# Copyright (C) 2026 Dan Brown
# SPDX-License-Identifier: GPL-3.0-or-later
#
"""Seal task output for the caller (DESIGN 9.2).

The core keeps finished tasks in Redis for 8 hours, output included, and masks only the input.
A caller that sends a public key gets the output encrypted for it: a fresh AES-GCM key encrypts
the JSON and RSA-OAEP (SHA-256) wraps that key. The format is the one of ns8-kopia, so the
Replication page and other modules open it the same way. Without a key the output is returned
as it is, which keeps api-cli on a node working.

cryptography comes with the core's Python environment; it is imported here only, so an action
that receives no key never needs it.
"""

import base64
import json
import os

from cryptography.exceptions import InvalidTag, UnsupportedAlgorithm
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding, rsa
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

from . import core

KEY_BITS = 2048
_OAEP = padding.OAEP(mgf=padding.MGF1(hashes.SHA256()), algorithm=hashes.SHA256(), label=None)


def load_public_key(text):
    """The caller's RSA key, from base64 DER (SPKI). Call it before changing any state."""
    try:
        key = serialization.load_der_public_key(base64.b64decode(text, validate=True))
    except (ValueError, TypeError, UnsupportedAlgorithm):
        key = None
    if not isinstance(key, rsa.RSAPublicKey) or key.key_size < KEY_BITS:
        # Not the key itself: it is public, but a long value only clutters the error
        raise core.ActionError('public_key', 'invalid_public_key', '')
    return key


def seal(payload, key):
    aes_key = AESGCM.generate_key(bit_length=256)
    iv = os.urandom(12)
    data = AESGCM(aes_key).encrypt(iv, json.dumps(payload).encode(), None)
    return {'sealed': {
        'key': base64.b64encode(key.encrypt(aes_key, _OAEP)).decode(),
        'iv': base64.b64encode(iv).decode(),
        'data': base64.b64encode(data).decode(),
    }}


def new_key_pair():
    """A key pair for one task: the private key never leaves this process."""
    private = rsa.generate_private_key(public_exponent=65537, key_size=KEY_BITS)
    public = private.public_key().public_bytes(serialization.Encoding.DER,
                                               serialization.PublicFormat.SubjectPublicKeyInfo)
    return private, base64.b64encode(public).decode()


class NotSealed(Exception):
    """The output came back in clear, or cannot be opened, though a key was sent."""


def open_sealed(output, private_key):
    sealed = output.get('sealed') if isinstance(output, dict) else None
    if not isinstance(sealed, dict):
        raise NotSealed('the output is not sealed')
    try:
        aes_key = private_key.decrypt(base64.b64decode(sealed['key']), _OAEP)
        data = AESGCM(aes_key).decrypt(base64.b64decode(sealed['iv']), base64.b64decode(sealed['data']), None)
        return json.loads(data)
    except (KeyError, TypeError, ValueError, InvalidTag) as e:
        raise NotSealed('the sealed output cannot be opened: %s' % type(e).__name__) from None
