// The bridge's secret store on macOS: generic-password items in the
// file-based keychain, created by the bridge itself through SecItem so their
// access list trusts only code with the bridge's designated requirement.
//
// User interaction is turned off for the whole process before any keychain
// call, so a call that would need a dialog (a locked keychain, or code the
// item does not trust) fails with errSecInteractionNotAllowed instead of
// showing one.
//
// `keychain` is NULL in production, which means the user's default keychain
// and search list. Tests and the release build's probe pass the absolute path
// of a throwaway keychain, which every call then uses alone.

#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

// SecKeychainSetUserInteractionAllowed and SecKeychainOpen are deprecated,
// but they are the only way to keep the file-based keychain from prompting
// and to point SecItem at a throwaway keychain.
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

enum {
  // The code is signed as required but without the hardened runtime.
  SESORI_NO_HARDENED_RUNTIME = 1,
  // CS_RUNTIME in the dynamic code signing status.
  SESORI_CS_RUNTIME = 0x10000,
};

int32_t sesori_keychain_disable_interaction(void) { return SecKeychainSetUserInteractionAllowed(false); }

int32_t sesori_keychain_check_code(const char *requirement_text) {
  SecCodeRef code = NULL;
  SecRequirementRef requirement = NULL;
  CFStringRef text = NULL;
  CFDictionaryRef info = NULL;
  OSStatus status = SecCodeCopySelf(kSecCSDefaultFlags, &code);
  if (status == errSecSuccess) {
    text = CFStringCreateWithCString(NULL, requirement_text, kCFStringEncodingUTF8);
    status = text == NULL ? errSecAllocate : SecRequirementCreateWithString(text, kSecCSDefaultFlags, &requirement);
  }
  if (status == errSecSuccess) status = SecCodeCheckValidity(code, kSecCSDefaultFlags, requirement);
  if (status == errSecSuccess) {
    status = SecCodeCopySigningInformation(code, kSecCSDynamicInformation, &info);
  }
  if (status == errSecSuccess) {
    CFNumberRef number = CFDictionaryGetValue(info, kSecCodeInfoStatus);
    uint32_t flags = 0;
    if (number == NULL || !CFNumberGetValue(number, kCFNumberSInt32Type, &flags) || !(flags & SESORI_CS_RUNTIME)) {
      status = SESORI_NO_HARDENED_RUNTIME;
    }
  }
  if (info != NULL) CFRelease(info);
  if (requirement != NULL) CFRelease(requirement);
  if (text != NULL) CFRelease(text);
  if (code != NULL) CFRelease(code);
  return status;
}

// A query for the bridge's items of `service`, `account` (NULL for all) in
// `keychain` (NULL for the default search list). Sets *keychain_ref, which
// the caller releases.
static OSStatus base_query(const char *keychain, const char *service, const char *account,
                           CFMutableDictionaryRef *query, SecKeychainRef *keychain_ref) {
  *keychain_ref = NULL;
  *query = NULL;
  // Again before every call, so no call can show a dialog even if it runs
  // before the store's check.
  OSStatus interaction = SecKeychainSetUserInteractionAllowed(false);
  if (interaction != errSecSuccess) return interaction;
  *query = CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  if (*query == NULL) return errSecAllocate;
  CFDictionarySetValue(*query, kSecClass, kSecClassGenericPassword);
  CFStringRef service_string = CFStringCreateWithCString(NULL, service, kCFStringEncodingUTF8);
  if (service_string == NULL) return errSecAllocate;
  CFDictionarySetValue(*query, kSecAttrService, service_string);
  CFRelease(service_string);
  if (account != NULL) {
    CFStringRef account_string = CFStringCreateWithCString(NULL, account, kCFStringEncodingUTF8);
    if (account_string == NULL) return errSecAllocate;
    CFDictionarySetValue(*query, kSecAttrAccount, account_string);
    CFRelease(account_string);
  }
  if (keychain != NULL) {
    OSStatus status = SecKeychainOpen(keychain, keychain_ref);
    if (status != errSecSuccess) return status;
    CFArrayRef search_list = CFArrayCreate(NULL, (const void **)keychain_ref, 1, &kCFTypeArrayCallBacks);
    if (search_list == NULL) return errSecAllocate;
    CFDictionarySetValue(*query, kSecMatchSearchList, search_list);
    CFRelease(search_list);
  }
  return errSecSuccess;
}

static void release_query(CFMutableDictionaryRef query, SecKeychainRef keychain_ref) {
  if (query != NULL) CFRelease(query);
  if (keychain_ref != NULL) CFRelease(keychain_ref);
}

int32_t sesori_keychain_write(const char *keychain, const char *service, const char *account, const char *label,
                              const uint8_t *bytes, int32_t length) {
  CFMutableDictionaryRef query = NULL;
  SecKeychainRef keychain_ref = NULL;
  OSStatus status = base_query(keychain, service, account, &query, &keychain_ref);
  CFDataRef data = status == errSecSuccess ? CFDataCreate(NULL, bytes, length) : NULL;
  if (status == errSecSuccess && data == NULL) status = errSecAllocate;
  if (status == errSecSuccess) {
    CFMutableDictionaryRef attributes =
        CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    if (attributes == NULL) {
      status = errSecAllocate;
    } else {
      CFDictionarySetValue(attributes, kSecValueData, data);
      status = SecItemUpdate(query, attributes);
      CFRelease(attributes);
    }
  }
  if (status == errSecItemNotFound) {
    // A new item: added with its label to the throwaway keychain, or to the
    // default one.
    CFDictionaryRemoveValue(query, kSecMatchSearchList);
    if (keychain_ref != NULL) CFDictionarySetValue(query, kSecUseKeychain, keychain_ref);
    CFStringRef label_string = CFStringCreateWithCString(NULL, label, kCFStringEncodingUTF8);
    if (label_string == NULL) {
      status = errSecAllocate;
    } else {
      CFDictionarySetValue(query, kSecAttrLabel, label_string);
      CFRelease(label_string);
      CFDictionarySetValue(query, kSecValueData, data);
      status = SecItemAdd(query, NULL);
    }
  }
  if (data != NULL) CFRelease(data);
  release_query(query, keychain_ref);
  return status;
}

int32_t sesori_keychain_read(const char *keychain, const char *service, const char *account, uint8_t **bytes,
                             int32_t *length) {
  *bytes = NULL;
  *length = 0;
  CFMutableDictionaryRef query = NULL;
  SecKeychainRef keychain_ref = NULL;
  OSStatus status = base_query(keychain, service, account, &query, &keychain_ref);
  CFTypeRef result = NULL;
  if (status == errSecSuccess) {
    CFDictionarySetValue(query, kSecReturnData, kCFBooleanTrue);
    CFDictionarySetValue(query, kSecMatchLimit, kSecMatchLimitOne);
    status = SecItemCopyMatching(query, &result);
  }
  if (status == errSecSuccess) {
    if (result == NULL || CFGetTypeID(result) != CFDataGetTypeID()) {
      status = errSecInternalError;
    } else {
      const CFIndex size = CFDataGetLength(result);
      *bytes = malloc(size > 0 ? (size_t)size : 1);
      if (*bytes == NULL) {
        status = errSecAllocate;
      } else {
        memcpy(*bytes, CFDataGetBytePtr(result), (size_t)size);
        *length = (int32_t)size;
      }
    }
  }
  if (result != NULL) CFRelease(result);
  release_query(query, keychain_ref);
  return status;
}

int32_t sesori_keychain_delete(const char *keychain, const char *service, const char *account) {
  CFMutableDictionaryRef query = NULL;
  SecKeychainRef keychain_ref = NULL;
  OSStatus status = base_query(keychain, service, account, &query, &keychain_ref);
  if (status == errSecSuccess) status = SecItemDelete(query);
  release_query(query, keychain_ref);
  return status;
}

// The accounts of every item of `service`, each ended by a newline, read from
// their attributes only, so no item's data is decrypted.
int32_t sesori_keychain_accounts(const char *keychain, const char *service, char **accounts) {
  *accounts = NULL;
  CFMutableDictionaryRef query = NULL;
  SecKeychainRef keychain_ref = NULL;
  OSStatus status = base_query(keychain, service, NULL, &query, &keychain_ref);
  CFTypeRef result = NULL;
  if (status == errSecSuccess) {
    CFDictionarySetValue(query, kSecReturnAttributes, kCFBooleanTrue);
    CFDictionarySetValue(query, kSecMatchLimit, kSecMatchLimitAll);
    status = SecItemCopyMatching(query, &result);
  }
  if (status == errSecItemNotFound) {
    status = errSecSuccess;
    *accounts = calloc(1, 1);
    if (*accounts == NULL) status = errSecAllocate;
  } else if (status == errSecSuccess) {
    if (result == NULL || CFGetTypeID(result) != CFArrayGetTypeID()) {
      status = errSecInternalError;
    } else {
      CFMutableStringRef joined = CFStringCreateMutable(NULL, 0);
      const CFIndex count = CFArrayGetCount(result);
      for (CFIndex index = 0; joined != NULL && index < count; index++) {
        CFDictionaryRef item = CFArrayGetValueAtIndex(result, index);
        CFStringRef account = CFDictionaryGetValue(item, kSecAttrAccount);
        if (account == NULL || CFGetTypeID(account) != CFStringGetTypeID()) continue;
        CFStringAppend(joined, account);
        CFStringAppend(joined, CFSTR("\n"));
      }
      if (joined == NULL) {
        status = errSecAllocate;
      } else {
        const CFIndex size = CFStringGetMaximumSizeForEncoding(CFStringGetLength(joined), kCFStringEncodingUTF8) + 1;
        *accounts = malloc((size_t)size);
        if (*accounts == NULL || !CFStringGetCString(joined, *accounts, size, kCFStringEncodingUTF8)) {
          status = errSecAllocate;
        }
        CFRelease(joined);
      }
    }
  }
  if (result != NULL) CFRelease(result);
  release_query(query, keychain_ref);
  return status;
}

void sesori_keychain_free(void *pointer) { free(pointer); }
