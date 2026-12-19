//
//  IsaDevScreens.swift
//  Hawaya · Owner: Isa Althawadi (202300386)
//
//  Isa's buttons in the Developer menu. Only Isa edits this file.
//  (Placeholder created by Yousif in Sprint 1.)
//

import SwiftUI

struct IsaDevScreens: View {
    var body: some View {
        NavigationLink("F9 · Provider Listings") {
            ProviderListings()
        }
        NavigationLink("F10 · Admin queue") {
                  AdminQueueView()
              }
          }
      }
