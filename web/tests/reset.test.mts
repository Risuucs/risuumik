import assert from "node:assert/strict";
import { test } from "node:test";
import { cleanOtp, isEmail, isOtp, passwordError, sendError, updateError, verifyError } from "../src/lib/reset.ts";

test("OTP: tempel bebas, panjang 6 sampai 10", () => {
  assert.equal(cleanOtp(" 123 456-78\n"), "12345678");
  assert.equal(cleanOtp("123456789012"), "1234567890");
  for (const ok of ["123456", "12345678", "1234567890"]) assert.ok(isOtp(ok), ok);
  for (const no of ["", "12345", "12345678901", "12a456"]) assert.ok(!isOtp(no), no);
});

test("email dan kata sandi", () => {
  assert.ok(isEmail("a@b.co"));
  for (const no of ["a", "a@b", "a b@c.id", "@c.id"]) assert.ok(!isEmail(no), no);
  assert.match(passwordError("12345", "12345")!, /minimal 6/);
  assert.match(passwordError("123456", "123457")!, /tidak sama/);
  assert.equal(passwordError("123456", "123456"), null);
});

test("galat kirim kode tidak membocorkan akun", () => {
  assert.equal(sendError(null), null);
  assert.equal(sendError({ code: "over_email_send_rate_limit", status: 429 }), null);
  assert.equal(sendError({ code: "unexpected_failure", status: 500 }), null);
  assert.match(sendError({ code: "over_request_rate_limit", status: 429 })!, /Terlalu sering/);
  assert.match(sendError({ name: "AuthRetryableFetchError", status: 0 })!, /terhubung/);
});

test("galat verifikasi dan simpan", () => {
  assert.match(verifyError({ code: "otp_expired", status: 403 }), /salah atau sudah kedaluwarsa/);
  assert.match(updateError({ code: "same_password", status: 422 }).message, /berbeda/);
  assert.equal(updateError({ code: "session_not_found", status: 403 }).expired, true);
  assert.equal(updateError({ status: 500 }).expired, undefined);
});
