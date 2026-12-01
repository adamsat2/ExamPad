//
//  StartScreenView.swift
//  ExamPad
//

import SwiftUI

struct StartScreenView: View {
    @EnvironmentObject var viewModel: ExamFlowViewModel
    @EnvironmentObject var assessmentManager: AssessmentManager
    
    var body: some View {
        VStack(spacing: 40) {
            Text("Exam Portal")
                .font(.system(size: 48, weight: .bold))
                .foregroundColor(Color.examTitle)
            
            VStack(spacing: 16) {
                Button(action: {
                    viewModel.navigateToQRScanner()
                }) {
                    HStack {
                        Image(systemName: "qrcode.viewfinder")
                        Text("Scan Exam (QR Code)")
                    }
                    .font(.title2)
                    .padding()
                    .frame(width: 300)
                    .background(Color.examButton)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                Button(action: {
                    viewModel.startPlayground(assessmentManager: assessmentManager)
                }) {
                    HStack {
                        Image(systemName: "pencil.and.ruler")
                        Text("Playground Mode")
                    }
                    .font(.title2)
                    .padding()
                    .frame(width: 300)
                    .background(Color(UIColor.secondarySystemBackground))
                    .foregroundColor(Color.examTitle)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.examTitle.opacity(0.35), lineWidth: 1.5)
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(UIColor.systemBackground))
    }
}

#Preview {
    StartScreenView()
        .environmentObject(ExamFlowViewModel())
        .environmentObject(AssessmentManager())
}
