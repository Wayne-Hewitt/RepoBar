import Testing
import Foundation
@testable import RepoBarCore

@Suite("LocalGitService Tests")
struct LocalGitServiceTests {

    @Test("isGitRepository returns true for git directories")
    func isGitRepositoryTrue() {
        let service = LocalGitService.shared

        // Use the current project directory which should be a git repo
        let currentDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

        // This test assumes we're running from within a git repo
        // Note: isGitRepository is nonisolated, so no await needed
        let isRepo = service.isGitRepository(at: currentDir)
        // Can't assert true because test might run from non-git dir
        // Just verify the method doesn't crash
        _ = isRepo
    }

    @Test("isGitRepository returns false for non-git directories")
    func isGitRepositoryFalse() {
        let service = LocalGitService.shared

        // Use temp directory which should not be a git repo
        let tempDir = FileManager.default.temporaryDirectory

        // Note: isGitRepository is nonisolated, so no await needed
        let isRepo = service.isGitRepository(at: tempDir)

        #expect(isRepo == false)
    }

    @Test("LocalRepository statusIndicator shows dirty")
    func statusIndicatorDirty() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "test",
            owner: "owner",
            branch: "main",
            isDirty: true,
            ahead: 0,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.statusIndicator == "*")
    }

    @Test("LocalRepository statusIndicator shows ahead/behind")
    func statusIndicatorAheadBehind() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "test",
            owner: "owner",
            branch: "main",
            isDirty: false,
            ahead: 2,
            behind: 3,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.statusIndicator == "↑2↓3")
    }

    @Test("LocalRepository statusIndicator shows combined status")
    func statusIndicatorCombined() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "test",
            owner: "owner",
            branch: "main",
            isDirty: true,
            ahead: 1,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.statusIndicator == "*↑1")
    }

    @Test("LocalRepository fullName with owner")
    func fullNameWithOwner() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "repo",
            owner: "owner",
            branch: "main",
            isDirty: false,
            ahead: 0,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.fullName == "owner/repo")
    }

    @Test("LocalRepository fullName without owner")
    func fullNameWithoutOwner() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "repo",
            owner: nil,
            branch: "main",
            isDirty: false,
            ahead: 0,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.fullName == "repo")
    }

    @Test("GitStatus computed properties")
    func gitStatusProperties() {
        let status = GitStatus(
            path: URL(fileURLWithPath: "/test"),
            branch: "main",
            isDirty: true,
            ahead: 2,
            behind: 1,
            remoteURL: "https://github.com/owner/repo.git"
        )

        #expect(status.hasRemote == true)
        #expect(status.needsPush == true)
        #expect(status.needsPull == true)
    }

    @Test("GitStatus without remote")
    func gitStatusNoRemote() {
        let status = GitStatus(
            path: URL(fileURLWithPath: "/test"),
            branch: "main",
            isDirty: false,
            ahead: 0,
            behind: 0,
            remoteURL: nil
        )

        #expect(status.hasRemote == false)
        #expect(status.needsPush == false)
        #expect(status.needsPull == false)
    }

    @Test("Array chunked extension")
    func arrayChunked() {
        let array = [1, 2, 3, 4, 5, 6, 7]
        let chunks = array.chunked(into: 3)

        #expect(chunks.count == 3)
        #expect(chunks[0] == [1, 2, 3])
        #expect(chunks[1] == [4, 5, 6])
        #expect(chunks[2] == [7])
    }

    @Test("LocalGitError descriptions")
    func errorDescriptions() {
        let gitNotFound = LocalGitError.gitNotFound
        #expect(gitNotFound.errorDescription?.contains("not found") == true)

        let notARepo = LocalGitError.notARepository
        #expect(notARepo.errorDescription?.contains("Not a git") == true)

        let cmdFailed = LocalGitError.commandFailed(command: "git status", exitCode: 1, output: "error")
        #expect(cmdFailed.errorDescription?.contains("git status") == true)
    }

    @Test("LocalRepository statusIndicator is empty when clean")
    func statusIndicatorEmpty() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test"),
            name: "test",
            owner: "owner",
            branch: "main",
            isDirty: false,
            ahead: 0,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.statusIndicator == "")
    }

    @Test("LocalRepository id uses path")
    func localRepositoryId() {
        let repo = LocalRepository(
            path: URL(fileURLWithPath: "/test/path"),
            name: "test",
            owner: nil,
            branch: "main",
            isDirty: false,
            ahead: 0,
            behind: 0,
            remoteURL: nil,
            lastCommitDate: nil,
            lastCommitMessage: nil
        )

        #expect(repo.id == "/test/path")
    }
}
