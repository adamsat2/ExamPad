//
//  QuestionnairePageView.swift
//  ExamPad
//

import SwiftUI

struct QuestionnairePageView: View {
    var isPlaygroundMode: Bool = false
    
    var body: some View {
        ZStack {
            Color.white
            
            VStack(spacing: 12) {
                Image(systemName: "doc.text.viewfinder")
                    .font(.system(size: 48))
                    .foregroundColor(.examTitle)
                
                Text(isPlaygroundMode ? "Exam Playground" : "Exam Questionnaire")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                
                Text(
                    isPlaygroundMode
                    ? "This is a practice playground, not a real exam. Guided Access is not required, and you can test the drawing tools and pages freely."
                    : "The supervisor's PDF will render on this page."
                )
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            }
        }
    }
}

#Preview {
    QuestionnairePageView()
        .frame(width: 400, height: 565)
        .shadow(radius: 4)
        .padding()
}
