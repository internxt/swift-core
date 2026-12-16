//
//  DriveAPIFolderFilesTests.swift
//  InternxtSwiftCoreTests
//

import XCTest
@testable import InternxtSwiftCore

final class DriveAPIFolderFilesTests: XCTestCase {

    private var api: DriveAPI!

    override func setUp() {
        super.setUp()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        api = DriveAPI(
            baseUrl: "https://drive.test/drive",
            authToken: "user-token",
            clientName: "drive-desktop-macos",
            clientVersion: "2.8.1",
            gatewayHeader: "gateway-key",
            urlSession: URLSession(configuration: configuration)
        )
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        api = nil
        super.tearDown()
    }

    func testGetFolderFilesByCursorRequestsV2EndpointWithThumbnailsAndCursor() async throws {
        var receivedRequest: URLRequest?
        MockURLProtocol.requestHandler = { request in
            receivedRequest = request
            let body = """
            {
                "files": [
                    {
                        "fileId": "file-1",
                        "type": "jpg",
                        "size": "1024",
                        "bucket": "bucket-1",
                        "userId": 1,
                        "modificationTime": "2026-12-10T04:14:42.000Z",
                        "createdAt": "2026-12-10T04:14:42.000Z",
                        "updatedAt": "2026-12-10T04:14:42.000Z",
                        "folderUuid": "folder-uuid-1",
                        "uuid": "file-uuid-1",
                        "plainName": "photo",
                        "status": "EXISTS",
                        "thumbnails": [
                            {
                                "bucketId": "bucket-1",
                                "bucketFile": "thumb-bucket-file-1",
                                "type": "jpg",
                                "maxWidth": 384,
                                "maxHeight": 512
                            }
                        ]
                    }
                ],
                "nextCursor": "next-page-token"
            }
            """
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
        }

        let response = try await api.getFolderFilesByCursor(
            folderUuid: "folder-uuid-1",
            cursor: "cursor-1",
            limit: 25,
            order: "DESC",
            withThumbnails: true
        )

        let url = try XCTUnwrap(receivedRequest?.url)
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryMap = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        XCTAssertEqual(receivedRequest?.httpMethod, "GET")
        XCTAssertEqual(components.path, "/drive/folders/v2/content/folder-uuid-1/files")
        XCTAssertEqual(queryMap["order"], "DESC")
        XCTAssertEqual(queryMap["limit"], "25")
        XCTAssertEqual(queryMap["cursor"], "cursor-1")
        XCTAssertEqual(queryMap["withThumbnails"], "true")
        XCTAssertEqual(receivedRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer user-token")
        XCTAssertEqual(receivedRequest?.value(forHTTPHeaderField: "x-internxt-desktop-header"), "gateway-key")

        XCTAssertEqual(response.nextCursor, "next-page-token")
        XCTAssertEqual(response.files.first?.thumbnails?.first?.bucketFile, "thumb-bucket-file-1")
    }

    func testGetFolderFilesByCursorOmitsWithThumbnailsAndEmptyCursorByDefault() async throws {
        var receivedRequest: URLRequest?
        MockURLProtocol.requestHandler = { request in
            receivedRequest = request
            let body = #"{"files":[],"nextCursor":null}"#
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
        }

        let response = try await api.getFolderFilesByCursor(folderUuid: "folder-uuid-1", cursor: "")

        let url = try XCTUnwrap(receivedRequest?.url)
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryNames = Set((components.queryItems ?? []).map(\.name))

        XCTAssertEqual(components.path, "/drive/folders/v2/content/folder-uuid-1/files")
        XCTAssertTrue(queryNames.contains("order"))
        XCTAssertTrue(queryNames.contains("limit"))
        XCTAssertFalse(queryNames.contains("cursor"))
        XCTAssertFalse(queryNames.contains("withThumbnails"))
        XCTAssertTrue(response.files.isEmpty)
        XCTAssertNil(response.nextCursor)
    }
}
