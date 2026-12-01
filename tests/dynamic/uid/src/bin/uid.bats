#include "share/atspre_staload.hats"
#use env as E

(* The test's own C, independent of env's: the uids the kernel gives this
   process, and SUDO_UID set to a value or removed from the environment. *)
$UNSAFE begin
%{#
#include <stdlib.h>
#include <unistd.h>
static unsigned int _uid_test_getuid(void) { return (unsigned int)getuid(); }
static unsigned int _uid_test_geteuid(void) { return (unsigned int)geteuid(); }
static void _uid_test_unset(void) { unsetenv("SUDO_UID"); }
static void _uid_test_set(const char *v) { setenv("SUDO_UID", v, 1); }
%}
end

fn want_uid (label: string, got: $E.sudo_uid, want: uint): int =
  case+ got of
  | ~$E.SudoUid(u) => if u = want then 0 else (println! ("FAIL: ", label, " uid ", u); 1)
  | ~$E.SudoUnset() => (println! ("FAIL: ", label, " unset"); 1)
  | ~$E.SudoMalformed() => (println! ("FAIL: ", label, " malformed"); 1)

fn want_unset (label: string, got: $E.sudo_uid): int =
  case+ got of
  | ~$E.SudoUid(u) => (println! ("FAIL: ", label, " uid ", u); 1)
  | ~$E.SudoUnset() => 0
  | ~$E.SudoMalformed() => (println! ("FAIL: ", label, " malformed"); 1)

fn want_malformed (label: string, got: $E.sudo_uid): int =
  case+ got of
  | ~$E.SudoUid(u) => (println! ("FAIL: ", label, " uid ", u); 1)
  | ~$E.SudoUnset() => (println! ("FAIL: ", label, " unset"); 1)
  | ~$E.SudoMalformed() => 0

fn set_sudo (v: string): void =
  $UNSAFE begin $extfcall(void, "_uid_test_set", v) end

implement main0 () = let
  val real = $UNSAFE begin $extfcall(uint, "_uid_test_getuid") end
  val eff = $UNSAFE begin $extfcall(uint, "_uid_test_geteuid") end
  val f1 = (if $E.uid_real() = real then 0 else (println! ("FAIL: real uid"); 1)): int
  val f2 = (if $E.uid_effective() = eff then 0 else (println! ("FAIL: effective uid"); 1)): int
  val () = $UNSAFE begin $extfcall(void, "_uid_test_unset") end
  val f3 = want_unset ("unset", $E.sudo_uid_read())
  val () = set_sudo "1000"
  val f4 = want_uid ("1000", $E.sudo_uid_read(), 1000u)
  val () = set_sudo "0"
  val f5 = want_uid ("0", $E.sudo_uid_read(), 0u)
  val () = set_sudo "4294967294"
  val f6 = want_uid ("largest", $E.sudo_uid_read(), 4294967294u)
  val () = set_sudo ""
  val f7 = want_malformed ("empty", $E.sudo_uid_read())
  val () = set_sudo "4294967295"
  val f8 = want_malformed ("-1 as uid_t", $E.sudo_uid_read())
  val () = set_sudo "99999999999999999999"
  val f9 = want_malformed ("overflow", $E.sudo_uid_read())
  val () = set_sudo "-1"
  val f10 = want_malformed ("sign", $E.sudo_uid_read())
  val () = set_sudo " 5"
  val f11 = want_malformed ("space", $E.sudo_uid_read())
  val () = set_sudo "12a"
  val f12 = want_malformed ("trailing", $E.sudo_uid_read())
  val () = $UNSAFE begin $extfcall(void, "_uid_test_unset") end
  val f13 = want_unset ("unset again", $E.sudo_uid_read())
  val total = f1 + f2 + f3 + f4 + f5 + f6 + f7 + f8 + f9 + f10 + f11 + f12 + f13
in if total = 0 then () else exit(1) end
