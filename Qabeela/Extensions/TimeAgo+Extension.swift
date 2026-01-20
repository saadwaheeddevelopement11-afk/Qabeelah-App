//
//  TimeAgo+Extension.swift
//  Qabeela
//
//  Created by macbook pro on 24/01/2025.
//

import Foundation

extension Date {
    
    func timeAgoDisplay(from date: Date) -> String {
        let now = Date()
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date, to: now)
        
        if calendar.isDateInToday(date) {
            if let hour = components.hour, hour > 0 {
                return hour == 1 ? "1 hour ago" : "\(hour) hours ago"
            } else if let minute = components.minute, minute > 0 {
                return minute == 1 ? "1 minute ago" : "\(minute) minutes ago"
            } else {
                return "now"
            }
        }
        
        if calendar.isDateInYesterday(date) {
            return "yesterday"
        }
        
        if let day = components.day, day < 30 {
            return day == 1 ? "1 day ago" : "\(day) days ago"
        }
        
        if let month = components.month, month > 0 {
            return month == 1 ? "1 month ago" : "\(month) months ago"
        }
        
        if let year = components.year, year > 0 {
            return year == 1 ? "1 year ago" : "\(year) years ago"
        }
        
        return "a while ago"
    }
}
