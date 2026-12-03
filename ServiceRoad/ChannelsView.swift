// Team channels: #dispatch, #shop, #safety… from the Ops team space (/api/ops/space). Posts, threads and replies;
// job links open the job. The server decides who sees which channel and refuses writes in the read-only demo.
import SwiftUI

struct Channel: Decodable, Identifiable, Hashable {
    struct Last: Decodable, Hashable { let author: String?; let body: String?; let createdAt: String? }
    let id: String
    let name: String
    let description: String?
    let last: Last?
    let unread: Int?
}
struct ChannelsResponse: Decodable { let channels: [Channel] }
struct Post: Decodable, Identifiable, Hashable {
    let id: String
    let channelId: String?
    let author: String
    let authorRole: String?
    let body: String
    let link: String?
    let createdAt: String
    let replies: Int?
}
struct PostsResponse: Decodable { let posts: [Post] }
struct ThreadResponse: Decodable { let post: Post?; let replies: [Post]? }

struct ChannelsView: View {
    @Environment(API.self) private var api
    @State private var channels: [Channel] = []
    @State private var error: String?

    var body: some View {
        RootStack {
            List {
                ForEach(channels) { c in
                    NavigationLink(value: c) {
                        HStack(spacing: 12) {
                            Text("#").font(SR.display(26)).foregroundStyle(SR.copper).frame(width: 36, height: 36)
                                .background(SR.copper.opacity(0.12), in: .rect(cornerRadius: 9))
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(c.name).font(.headline).foregroundStyle(SR.text)
                                    Spacer()
                                    Text(ago(c.last?.createdAt)).font(SR.mono(11)).foregroundStyle(SR.muted)
                                }
                                Text(c.last.map { "\($0.author ?? ""): \($0.body ?? "")" } ?? (c.description ?? ""))
                                    .font(.subheadline).foregroundStyle(SR.muted).lineLimit(2)
                            }
                            if let u = c.unread, u > 0 {
                                Text("\(u)").font(SR.mono(11, .bold)).foregroundStyle(SR.ink).padding(.horizontal, 7).padding(.vertical, 3).background(SR.copper, in: .capsule)
                            }
                        }.padding(.vertical, 4)
                    }
                    .listRowBackground(SR.panel)
                }
            }
            .scrollContentBackground(.hidden).background(SR.ink)
            .navigationTitle("Channels")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .navigationDestination(for: Channel.self) { ChannelFeed(channel: $0) }
            .navigationDestination(for: Post.self) { ThreadView(post: $0) }
            .refreshable { await load() }
            .overlay { if channels.isEmpty { if let error { ContentUnavailableView("Channels didn't load", systemImage: "bubble.left.and.exclamationmark.bubble.right", description: Text(error)) } else { ProgressView().tint(SR.copper) } } }
        }
        .task { await load() }
    }

    private func load() async {
        do { channels = (try await api.get("/api/ops/space/channels") as ChannelsResponse).channels; error = nil } catch { self.error = error.localizedDescription }
    }
}

struct ChannelFeed: View {
    @Environment(API.self) private var api
    let channel: Channel
    @State private var posts: [Post] = []
    @State private var draft = ""
    @State private var notice: String?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if let d = channel.description { Text(d).font(.footnote).foregroundStyle(SR.muted).padding(.horizontal, 16).padding(.bottom, 12) }
                    ForEach(posts) { p in
                        NavigationLink(value: p) { PostRow(post: p) }.buttonStyle(.plain)
                        Divider().overlay(SR.line).padding(.leading, 64)
                    }
                    Color.clear.frame(height: 1).id("end")
                }
            }
            .defaultScrollAnchor(.bottom)
            .onChange(of: posts) { proxy.scrollTo("end") }
        }
        .background(SR.ink)
        .navigationTitle("#\(channel.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { Composer(placeholder: "Message #\(channel.name)", draft: $draft, notice: $notice) { await send() } }
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        posts = ((try? await api.get("/api/ops/space/channels/\(channel.id)/posts") as PostsResponse)?.posts ?? []).sorted { $0.createdAt < $1.createdAt }
    }
    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines); guard !text.isEmpty else { return }
        do {
            let _: OK? = try await api.post("/api/ops/space/channels/\(channel.id)/posts", ["body": text])
            draft = ""; SR.tap(.medium); await load()
        } catch { notice = error.localizedDescription; UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    }
}

struct PostRow: View {
    let post: Post
    var compact = false
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Avatar(name: post.author, size: 38)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(post.author).font(.subheadline.weight(.bold)).foregroundStyle(SR.text)
                    if let r = post.authorRole { Text(r == "field" ? "CREW" : r.uppercased()).font(SR.mono(9)).foregroundStyle(SR.muted).padding(.horizontal, 5).padding(.vertical, 2).background(SR.panel2, in: .rect(cornerRadius: 4)) }
                    Text(ago(post.createdAt)).font(SR.mono(11)).foregroundStyle(SR.muted)
                }
                Text(post.body).font(.body).foregroundStyle(SR.text.opacity(0.92)).fixedSize(horizontal: false, vertical: true)
                if let l = post.link, l.hasPrefix("job:") {
                    Label(l.replacingOccurrences(of: "job:j-", with: "J-").uppercased(), systemImage: "shippingbox.fill")
                        .font(SR.mono(11)).foregroundStyle(SR.copper).padding(.horizontal, 8).padding(.vertical, 5)
                        .background(SR.copper.opacity(0.1), in: .rect(cornerRadius: 6))
                }
                if !compact, let n = post.replies, n > 0 {
                    Label("\(n) \(n == 1 ? "reply" : "replies")", systemImage: "arrowshape.turn.up.left.fill").font(.caption.weight(.semibold)).foregroundStyle(SR.info)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .contentShape(.rect)
    }
}

struct ThreadView: View {
    @Environment(API.self) private var api
    let post: Post
    @State private var replies: [Post] = []
    @State private var draft = ""
    @State private var notice: String?
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                PostRow(post: post, compact: true)
                HStack { Kicker(text: "\(replies.count) \(replies.count == 1 ? "reply" : "replies")", color: SR.muted); Rectangle().fill(SR.line).frame(height: 1) }.padding(.horizontal, 16).padding(.vertical, 6)
                ForEach(replies) { PostRow(post: $0, compact: true) }
            }
        }
        .background(SR.ink)
        .navigationTitle("Thread").navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { Composer(placeholder: "Reply", draft: $draft, notice: $notice) { await send() } }
        .task { await load() }
    }
    private func load() async { replies = (try? await api.get("/api/ops/space/posts/\(post.id)/thread") as ThreadResponse)?.replies ?? [] }
    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines); guard !text.isEmpty else { return }
        do { let _: OK? = try await api.post("/api/ops/space/channels/\(post.channelId ?? "")/posts", ["body": text, "parent_id": post.id]); draft = ""; await load() }
        catch { notice = error.localizedDescription }
    }
}

struct Composer: View {
    let placeholder: String
    @Binding var draft: String
    @Binding var notice: String?
    let send: () async -> Void
    var body: some View {
        VStack(spacing: 6) {
            if let notice {
                Text(notice).font(.caption).foregroundStyle(SR.warn).frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture { self.notice = nil }
            }
            HStack(spacing: 10) {
                TextField(placeholder, text: $draft, axis: .vertical).lineLimit(1...5)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(SR.panel2, in: .rect(cornerRadius: 18)).foregroundStyle(SR.text)
                Button { Task { await send() } } label: {
                    Image(systemName: "arrow.up").font(.headline.weight(.bold)).foregroundStyle(SR.ink).frame(width: 38, height: 38)
                        .background(draft.isEmpty ? SR.muted : SR.copper, in: .circle)
                }.disabled(draft.isEmpty)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}
