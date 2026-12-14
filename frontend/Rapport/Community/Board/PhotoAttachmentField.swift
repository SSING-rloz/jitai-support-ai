//
//  PhotoAttachmentField.swift
//  Rapport
//

import SwiftUI
import PhotosUI
import UIKit
import ImageIO

// 공통 이미지 선택 영역
struct PhotoAttachmentField: View {
    // 선택한 이미지와 기존 이미지 경로
    @Binding var imageData: Data?
    @Binding var existingReference: String?
    // 이미지 로딩 상태와 오류 내용
    @Binding var isLoading: Bool
    @Binding var errorMessage: String?
    @State private var selection: PhotosPickerItem?

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 앨범에서 이미지 선택
            PhotosPicker(selection: $selection, matching: .images) {
                VStack(spacing: 5) {
                    if isLoading {
                        ProgressView()
                    } else if let imageData, let image = UIImage(data: imageData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 154, height: 110)
                            .clipped()
                    } else if let existingReference {
                        CommunityImage(reference: existingReference)
                            .frame(width: 154, height: 110).clipped()
                    } else {
                        Image(systemName: "plus").font(.system(size: 28, weight: .bold))
                        Text("이미지 추가").font(.system(size: 14))
                    }
                }
                .frame(width: 156, height: 114)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .disabled(isLoading)
            .accessibilityLabel(imageData == nil && existingReference == nil ? "이미지 추가" : "이미지 변경")
            // 선택한 이미지 삭제
            if imageData != nil || existingReference != nil {
                Button("삭제", role: .destructive) {
                    selection = nil
                    imageData = nil
                    existingReference = nil
                }
                .font(.system(size: 14))
                .frame(minHeight: 44)
                .disabled(isLoading)
            }
        }
        // 선택한 이미지 불러오기
        .task(id: selection) {
            guard let selection else { return }
            isLoading = true
            defer { if self.selection == selection { isLoading = false } }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self) else {
                    throw PhotoLoadingError.unreadable
                }
                // 화면이 멈추지 않도록 별도 작업에서 이미지 크기 조정
                let compressed = try await Task.detached(priority: .userInitiated) {
                    try PhotoProcessor.compress(data)
                }.value
                // 이전 사진 선택 결과가 새 선택을 덮어쓰지 않도록 확인
                try Task.checkCancellation()
                guard self.selection == selection else { return }
                existingReference = nil
                imageData = compressed
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
        }
    }
}

// 이미지 로딩 오류
enum PhotoLoadingError: LocalizedError {
    case unreadable

    var errorDescription: String? { "사진을 읽을 수 없습니다. 다른 사진을 선택해 주세요." }
}

// 이미지 변환 처리
private enum PhotoProcessor {
    // 이미지 크기 조정 및 JPEG 변환
    static func compress(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw PhotoLoadingError.unreadable
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                let jpeg = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.82) else {
            throw PhotoLoadingError.unreadable
        }
        return jpeg
    }
}
