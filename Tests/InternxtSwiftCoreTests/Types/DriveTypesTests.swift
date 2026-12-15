//
//  DriveTypesTests.swift
//  InternxtSwiftCore
//

import Foundation
import XCTest
@testable import InternxtSwiftCore

final class DriveTypesTests: XCTestCase {

    private let folderJson = """
    {
        "type": "folder",
        "uuid": "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50",
        "parentUuid": "9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d",
        "plainName": "Documents",
        "bucket": "bucket-id",
        "userId": 1,
        "encryptVersion": "03-aes",
        "size": 0,
        "status": "EXISTS",
        "createdAt": "2026-10-20T10:00:00.000Z",
        "updatedAt": "2026-10-20T10:00:00.000Z"
    }
    """

    private let fileJson = """
    {
        "uuid": "1b2c3d4e-5f60-4718-8293-a4b5c6d7e8f9",
        "fileId": "network-file-id",
        "folderUuid": "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50",
        "plainName": "",
        "type": "dockerfile",
        "size": "1024",
        "bucket": "bucket-id",
        "userId": 1,
        "encryptVersion": "03-aes",
        "status": "EXISTS",
        "modificationTime": "2026-10-20T10:00:00.000Z",
        "createdAt": "2026-10-20T10:00:00.000Z",
        "updatedAt": "2026-10-20T10:00:00.000Z"
    }
    """

    private func decode<T: Decodable>(_ type: T.Type, from json: String) throws -> T {
        return try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    func testFolderModelsDecodeWithoutDeprecatedFields() throws {
        XCTAssertEqual(try decode(GetFolderFoldersResult.self, from: folderJson).plainName, "Documents")
        XCTAssertEqual(try decode(GetFolderMetaByIdResponse.self, from: folderJson).plainName, "Documents")
        XCTAssertEqual(try decode(GetFolderMetaByIdResponse.self, from: folderJson).status, "EXISTS")
        XCTAssertEqual(try decode(CreateFolderResponseNew.self, from: folderJson).plainName, "Documents")
        XCTAssertEqual(try decode(UpdateFolderResponse.self, from: folderJson).plainName, "Documents")
        XCTAssertEqual(try decode(FolderResponse.self, from: folderJson).plainName, "Documents")
    }

    func testFolderModelsKeepNumericIdsAndRemovedWhenTheyArrive() throws {
        let legacyFolderJson = folderJson.replacingOccurrences(
            of: "\"type\": \"folder\",",
            with: "\"type\": \"folder\", \"id\": 42, \"parentId\": 7, \"removed\": false,"
        )

        let listedFolder = try decode(GetFolderFoldersResult.self, from: legacyFolderJson)
        let folderMeta = try decode(GetFolderMetaByIdResponse.self, from: legacyFolderJson)
        let createdFolder = try decode(CreateFolderResponseNew.self, from: legacyFolderJson)
        let folder = try decode(FolderResponse.self, from: legacyFolderJson)

        XCTAssertEqual(listedFolder.id, 42)
        XCTAssertEqual(listedFolder.parentId, 7)
        XCTAssertEqual(listedFolder.removed, false)
        XCTAssertEqual(folderMeta.id, 42)
        XCTAssertEqual(folderMeta.parentId, 7)
        XCTAssertEqual(folderMeta.removed, false)
        XCTAssertEqual(createdFolder.id, 42)
        XCTAssertEqual(createdFolder.parentId, 7)
        XCTAssertEqual(createdFolder.removed, false)
        XCTAssertEqual(folder.id, 42)
        XCTAssertEqual(folder.parentId, 7)
        XCTAssertEqual(folder.removed, false)

        let unifiedMeta = DriveUtils.convertFolderMetaToUnified(folderMeta: folderMeta)

        XCTAssertEqual(unifiedMeta.parentId, 7)
        XCTAssertEqual(unifiedMeta.removed, false)
    }

    func testRootFolderMetaDecodesWithoutPlainName() throws {
        let rootFolderJson = """
        {
            "type": "folder",
            "uuid": "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50",
            "parentUuid": null,
            "plainName": null,
            "bucket": "bucket-id",
            "userId": 1,
            "encryptVersion": "03-aes",
            "status": "EXISTS",
            "createdAt": "2022-11-03T15:21:29.000Z",
            "updatedAt": "2022-11-03T15:21:29.000Z"
        }
        """

        let rootMeta = try decode(GetFolderMetaByIdResponse.self, from: rootFolderJson)

        XCTAssertNil(rootMeta.plainName)
        XCTAssertEqual(rootMeta.bucket, "bucket-id")
    }

    func testFolderListingAndExistenceDecodeWithoutPlainName() throws {
        let folderWithoutPlainNameJson = folderJson.replacingOccurrences(
            of: "\"plainName\": \"Documents\"",
            with: "\"plainName\": null"
        )

        XCTAssertNil(try decode(GetFolderFoldersResult.self, from: folderWithoutPlainNameJson).plainName)
        XCTAssertNil(try decode(FolderResponse.self, from: folderWithoutPlainNameJson).plainName)
    }

    func testFileModelsDecodeWithoutDeprecatedFields() throws {
        XCTAssertEqual(try decode(GetFolderFilesResultV2.self, from: fileJson).plainName, "")
        XCTAssertEqual(try decode(GetFileMetaByIdResponseV2.self, from: fileJson).plainName, "")
        XCTAssertEqual(try decode(CreateFileResponseNew.self, from: fileJson).plain_name, "")
        XCTAssertNil(try decode(GetFolderFilesResultV2.self, from: fileJson).folderId)
        XCTAssertNil(try decode(GetFileMetaByIdResponseV2.self, from: fileJson).folderId)
        XCTAssertNil(try decode(CreateFileResponseNew.self, from: fileJson).folderId)
    }

    func testFileModelsKeepNumericFolderIdWhenItArrives() throws {
        let legacyFileJson = fileJson.replacingOccurrences(
            of: "\"fileId\": \"network-file-id\",",
            with: "\"fileId\": \"network-file-id\", \"folderId\": 7,"
        )

        let fileMeta = try decode(GetFileMetaByIdResponseV2.self, from: legacyFileJson)

        XCTAssertEqual(try decode(GetFolderFilesResultV2.self, from: legacyFileJson).folderId, 7)
        XCTAssertEqual(fileMeta.folderId, 7)
        XCTAssertEqual(try decode(CreateFileResponseNew.self, from: legacyFileJson).folderId, 7)
        XCTAssertEqual(DriveUtils.convertFileMetaToUnified(fileMeta: fileMeta).folderId, 7)
    }

    func testCreateFilePayloadSendsFolderUuidAndNoDeprecatedFields() throws {
        let payload = CreateFileDataNew(
            fileId: "network-file-id",
            type: "pdf",
            bucket: "bucket-id",
            size: 1024,
            plainName: "report",
            folderUuid: "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50"
        )

        let body = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any]
        )

        XCTAssertEqual(body["folderUuid"] as? String, "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50")
        XCTAssertEqual(body["plainName"] as? String, "report")
        XCTAssertNil(body["folder_id"])
        XCTAssertNil(body["name"])
    }

    func testWhenAMovedFileComesBackThenItsNewNameAndFolderAreRead() throws {
        let json = """
        {
            "uuid": "1b2c3d4e-5f60-4718-8293-a4b5c6d7e8f9",
            "plainName": "report 2",
            "type": "txt",
            "size": "1024",
            "folderUuid": "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50",
            "createdAt": "2026-10-20T10:00:00.000Z",
            "updatedAt": "2026-10-21T10:00:00.000Z"
        }
        """

        let response = try JSONDecoder().decode(MoveFileResponseNew.self, from: Data(json.utf8))

        XCTAssertEqual(response.plainName, "report 2")
        XCTAssertEqual(response.folderUuid, "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50")
        XCTAssertEqual(response.updatedAt, "2026-10-21T10:00:00.000Z")
    }

    func testWhenAMovedFolderComesBackThenItsNewNameAndParentAreRead() throws {
        let response = try JSONDecoder().decode(MoveFolderResponseNew.self, from: Data(folderJson.utf8))

        XCTAssertEqual(response.plainName, "Documents")
        XCTAssertEqual(response.parentUuid, "9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d")
        XCTAssertEqual(response.updatedAt, "2026-10-20T10:00:00.000Z")
    }

    func testWhenARenamedFileComesBackThenItsNewNameAndFolderAreRead() throws {
        let response = try JSONDecoder().decode(UpdateFileResponseNew.self, from: Data(fileJson.utf8))

        XCTAssertEqual(response.plainName, "")
        XCTAssertEqual(response.type, "dockerfile")
        XCTAssertEqual(response.folderUuid, "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50")
        XCTAssertNotNil(response.updatedAt)
    }

    func testWhenARenamedFolderComesBackThenItsNewNameAndParentAreRead() throws {
        let response = try JSONDecoder().decode(UpdateFolderResponse.self, from: Data(folderJson.utf8))

        XCTAssertEqual(response.plainName, "Documents")
        XCTAssertEqual(response.parentUuid, "9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d")
        XCTAssertEqual(response.updatedAt, "2026-10-20T10:00:00.000Z")
    }

    func testWhenAFileIsMovedWithoutANewNameThenOnlyTheDestinationIsSent() throws {
        let payload = MoveFilePayloadNew(destinationFolder: "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50")

        let body = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any]
        )

        XCTAssertEqual(body.keys.sorted(), ["destinationFolder"])
    }

    func testWhenAFileIsMovedWithANewNameThenTheNameAndTypeAreSentWithTheDestination() throws {
        let payload = MoveFilePayloadNew(
            destinationFolder: "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50",
            name: "report 2",
            type: "txt"
        )

        let body = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any]
        )

        XCTAssertEqual(body["destinationFolder"] as? String, "4f1c6a52-2f5e-4a8c-9f6e-0b1d2c3e4f50")
        XCTAssertEqual(body["name"] as? String, "report 2")
        XCTAssertEqual(body["type"] as? String, "txt")
    }

    func testFolderFilesCursorResponseDecodesThumbnailsAndNextCursor() throws {
        let json = """
        {
            "files": [
                {
                    "fileId": "6b1a273150ad5bbd79d9e207",
                    "folderId": 284574175,
                    "type": "jpg",
                    "size": "31236",
                    "bucket": "5c8e7b8c9629efa331a3faa1",
                    "encryptVersion": "03-aes",
                    "userId": 1169521,
                    "modificationTime": "2026-12-10T04:14:42.000Z",
                    "createdAt": "2026-12-10T04:14:42.219Z",
                    "updatedAt": "2026-12-10T04:14:42.000Z",
                    "folderUuid": "01a25e28-ed11-715c-b171-ff357646a88b",
                    "uuid": "01a25e29-1c2b-778d-a62b-75dfaabb036e",
                    "plainName": "cedula",
                    "status": "EXISTS",
                    "thumbnails": [
                        {
                            "id": 532058349,
                            "fileId": 0,
                            "fileUuid": "01a25e29-1c2b-778d-a62b-75dfaabb036e",
                            "type": "jpg",
                            "size": "20569",
                            "bucketId": "5c8e7b8c9629efa331a3faa1",
                            "bucketFile": "6b1a2733f0c9a372076e73bf",
                            "encryptVersion": "03-aes",
                            "createdAt": "2026-12-10T04:14:43.511Z",
                            "updatedAt": "2026-12-10T04:14:43.511Z",
                            "maxWidth": 384,
                            "maxHeight": 512
                        }
                    ]
                }
            ],
            "nextCursor": "cursor-page-2"
        }
        """

        let response = try decode(GetFolderFilesCursorResponse.self, from: json)

        XCTAssertEqual(response.nextCursor, "cursor-page-2")
        XCTAssertEqual(response.files.count, 1)
        let file = try XCTUnwrap(response.files.first)
        XCTAssertEqual(file.uuid, "01a25e29-1c2b-778d-a62b-75dfaabb036e")
        XCTAssertEqual(file.folderUuid, "01a25e28-ed11-715c-b171-ff357646a88b")
        let thumb = try XCTUnwrap(file.thumbnails?.first)
        XCTAssertEqual(thumb.bucketId, "5c8e7b8c9629efa331a3faa1")
        XCTAssertEqual(thumb.bucketFile, "6b1a2733f0c9a372076e73bf")
        XCTAssertEqual(thumb.maxWidth, 384)
        XCTAssertEqual(thumb.maxHeight, 512)
        XCTAssertEqual(thumb.type, "jpg")
        XCTAssertEqual(thumb.size, "20569")
    }

    func testFileThumbnailDecodesWithOnlyRequiredBucketFields() throws {
        let json = """
        {
            "bucketId": "bucket-1",
            "bucketFile": "thumb-file-1"
        }
        """

        let thumb = try decode(FileThumbnail.self, from: json)

        XCTAssertEqual(thumb.bucketId, "bucket-1")
        XCTAssertEqual(thumb.bucketFile, "thumb-file-1")
        XCTAssertNil(thumb.id)
        XCTAssertNil(thumb.fileId)
        XCTAssertNil(thumb.maxWidth)
    }

    func testFolderFilesResponseV2DecodesWithoutThumbnailsOrFolderUuid() throws {
        let json = """
        {
            "files": [
                {
                    "fileId": "6b1a273150ad5bbd79d9e207",
                    "type": "pdf",
                    "size": "1024",
                    "bucket": "bucket-1",
                    "userId": 1,
                    "modificationTime": "2026-12-10T04:14:42.000Z",
                    "createdAt": "2026-12-10T04:14:42.219Z",
                    "updatedAt": "2026-12-10T04:14:42.000Z",
                    "uuid": "01a25e29-1c2b-778d-a62b-75dfaabb036e",
                    "plainName": "document",
                    "status": "EXISTS"
                }
            ]
        }
        """

        let response = try decode(GetFolderFilesResponseV2.self, from: json)
        let file = try XCTUnwrap(response.files.first)

        XCTAssertEqual(file.uuid, "01a25e29-1c2b-778d-a62b-75dfaabb036e")
        XCTAssertNil(file.folderUuid)
        XCTAssertNil(file.thumbnails)
    }
}
