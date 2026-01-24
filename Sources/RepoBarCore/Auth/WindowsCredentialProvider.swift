import Foundation

#if os(Windows)
import WinSDK

/// Windows Credential Manager implementation of CredentialProvider.
/// Uses the Windows Credential Manager API (wincred.h) for secure token storage.
public actor WindowsCredentialProvider: CredentialProvider {
    public init() {}

    public func store(service: String, account: String, token: String) async throws {
        let targetName = makeTargetName(service: service, account: account)

        guard let tokenData = token.data(using: .utf8) else {
            throw CredentialError.invalidData
        }

        try targetName.withCString(encodedAs: UTF16.self) { targetNamePtr in
            try account.withCString(encodedAs: UTF16.self) { userNamePtr in
                try tokenData.withUnsafeBytes { tokenBytes in
                    var credential = CREDENTIALW()
                    credential.Type = DWORD(CRED_TYPE_GENERIC)
                    credential.TargetName = UnsafeMutablePointer(mutating: targetNamePtr)
                    credential.UserName = UnsafeMutablePointer(mutating: userNamePtr)
                    credential.CredentialBlobSize = DWORD(tokenData.count)
                    credential.CredentialBlob = UnsafeMutablePointer(
                        mutating: tokenBytes.bindMemory(to: UInt8.self).baseAddress
                    )
                    credential.Persist = DWORD(CRED_PERSIST_LOCAL_MACHINE)

                    guard CredWriteW(&credential, 0) else {
                        let error = GetLastError()
                        throw CredentialError.storeFailed("Windows error code: \(error)")
                    }
                }
            }
        }
    }

    public func retrieve(service: String, account: String) async throws -> String? {
        let targetName = makeTargetName(service: service, account: account)

        var credentialPtr: PCREDENTIALW?

        let success = targetName.withCString(encodedAs: UTF16.self) { targetNamePtr in
            CredReadW(targetNamePtr, DWORD(CRED_TYPE_GENERIC), 0, &credentialPtr)
        }

        guard success, let credential = credentialPtr?.pointee else {
            let error = GetLastError()
            if error == ERROR_NOT_FOUND {
                return nil
            }
            throw CredentialError.retrieveFailed("Windows error code: \(error)")
        }

        defer {
            CredFree(credentialPtr)
        }

        guard credential.CredentialBlobSize > 0,
              let blobPtr = credential.CredentialBlob else {
            return nil
        }

        let data = Data(bytes: blobPtr, count: Int(credential.CredentialBlobSize))
        return String(data: data, encoding: .utf8)
    }

    public func delete(service: String, account: String) async throws {
        let targetName = makeTargetName(service: service, account: account)

        let success = targetName.withCString(encodedAs: UTF16.self) { targetNamePtr in
            CredDeleteW(targetNamePtr, DWORD(CRED_TYPE_GENERIC), 0)
        }

        if !success {
            let error = GetLastError()
            if error == ERROR_NOT_FOUND {
                // Not found is not an error for delete
                return
            }
            throw CredentialError.deleteFailed("Windows error code: \(error)")
        }
    }

    public func listAccounts(service: String) async throws -> [String] {
        let filter = "\(service)/*"
        var credentialsPtr: UnsafeMutablePointer<PCREDENTIALW?>?
        var count: DWORD = 0

        let success = filter.withCString(encodedAs: UTF16.self) { filterPtr in
            CredEnumerateW(filterPtr, 0, &count, &credentialsPtr)
        }

        if !success {
            let error = GetLastError()
            if error == ERROR_NOT_FOUND {
                return []
            }
            throw CredentialError.retrieveFailed("Windows error code: \(error)")
        }

        defer {
            CredFree(credentialsPtr)
        }

        var accounts: [String] = []
        for i in 0..<Int(count) {
            if let credentialPtr = credentialsPtr?[i],
               let userName = credentialPtr.pointee.UserName {
                let name = String(decodingCString: userName, as: UTF16.self)
                accounts.append(name)
            }
        }

        return accounts
    }

    private func makeTargetName(service: String, account: String) -> String {
        "\(service)/\(account)"
    }
}

#else

/// Stub implementation for non-Windows platforms.
/// On macOS, you would use Keychain; on Linux, libsecret.
public actor WindowsCredentialProvider: CredentialProvider {
    public init() {}

    public func store(service: String, account: String, token: String) async throws {
        throw CredentialError.unsupportedPlatform
    }

    public func retrieve(service: String, account: String) async throws -> String? {
        throw CredentialError.unsupportedPlatform
    }

    public func delete(service: String, account: String) async throws {
        throw CredentialError.unsupportedPlatform
    }

    public func listAccounts(service: String) async throws -> [String] {
        throw CredentialError.unsupportedPlatform
    }
}

#endif
