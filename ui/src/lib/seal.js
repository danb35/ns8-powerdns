//
// Copyright (C) 2026 Dan Brown
// SPDX-License-Identifier: GPL-3.0-or-later
//
// The core keeps task output in Redis for 8 hours. Actions that return a
// secret encrypt it for a key pair that exists only in this page (DESIGN 9.2).
// The format is the one of ns8-kopia: RSA-OAEP SHA-256 wraps an AES-GCM key.

const RSA = {
  name: "RSA-OAEP",
  modulusLength: 2048,
  publicExponent: new Uint8Array([1, 0, 1]),
  hash: "SHA-256",
};

function toBase64(buffer) {
  return btoa(String.fromCharCode(...new Uint8Array(buffer)));
}

function fromBase64(text) {
  return Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
}

// The private key cannot be exported, even by this page
export async function createSealKey() {
  const pair = await crypto.subtle.generateKey(RSA, false, [
    "encrypt",
    "decrypt",
  ]);
  const spki = await crypto.subtle.exportKey("spki", pair.publicKey);
  return { publicKey: toBase64(spki), privateKey: pair.privateKey };
}

export class NotSealedError extends Error {}

// A key was sent: output in clear means the secret went through Redis in clear
export async function openSealed(output, seal) {
  if (!output || !output.sealed) {
    throw new NotSealedError("the output is not sealed");
  }
  const rawKey = await crypto.subtle.decrypt(
    { name: "RSA-OAEP" },
    seal.privateKey,
    fromBase64(output.sealed.key)
  );
  const aesKey = await crypto.subtle.importKey(
    "raw",
    rawKey,
    "AES-GCM",
    false,
    ["decrypt"]
  );
  const data = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: fromBase64(output.sealed.iv) },
    aesKey,
    fromBase64(output.sealed.data)
  );
  return JSON.parse(new TextDecoder().decode(data));
}
