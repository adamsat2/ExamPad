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
                        Text("Scan Exam")
                        Image(systemName: "qrcode.viewfinder")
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
                        Text("Playground Mode")
                        Image(systemName: "pencil.and.ruler")
                    }
                    .font(.title2)
                    .padding()
                    .frame(width: 300)
                    .background(Color.examButton)
                    .foregroundColor(.white)
                    .cornerRadius(12)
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
