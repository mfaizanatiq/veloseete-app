import SwiftUI
import AuthenticationServices

struct AuthView: View {
    @EnvironmentObject private var auth: AuthService

    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var showPassword = false
    @State private var showForgot = false
    @State private var resetEmail = ""
    @State private var resetSuccess = false
    @State private var resetError = ""
    @State private var localError = ""
    @State private var appleNonceHash = ""
    @State private var legalDocument: AppLegal.Document?
    @FocusState private var focusedField: Field?

    private enum Field { case name, email, password, reset }

    /// Account-linking after Apple/Google collision must use the existing password login.
    private var isLinkingExistingAccount: Bool {
        auth.pendingLinkEmail != nil || auth.pendingLinkCredentialActive
    }

    private var showingSignUp: Bool {
        isSignUp && !isLinkingExistingAccount
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VS.Spacing.lg) {
                VStack(alignment: .leading, spacing: VS.Spacing.xs) {
                    Text("Veloseete")
                        .font(VS.TextStyle.largeTitle())
                        .foregroundStyle(VS.Color.textPrimary)

                    Text(showingSignUp ? TrackyVoice.Soft.createAccount : TrackyVoice.Soft.welcomeBack)
                        .font(VS.TextStyle.body())
                        .foregroundStyle(VS.Color.textSecondary)
                    Text(TrackyVoice.Soft.authTagline)
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.textTertiary)
                }
                .padding(.top, 48)

                socialButtons

                HStack(spacing: VS.Spacing.sm) {
                    Rectangle().fill(VS.Color.divider).frame(height: 1)
                    Text(TrackyVoice.Soft.orEmail)
                        .font(VS.TextStyle.caption(.medium))
                        .foregroundStyle(VS.Color.textTertiary)
                    Rectangle().fill(VS.Color.divider).frame(height: 1)
                }

                if isLinkingExistingAccount {
                    pendingLinkBanner
                }

                VStack(spacing: VS.Spacing.row) {
                    if showingSignUp {
                        authField(
                            title: "Name",
                            text: $displayName,
                            field: .name,
                            placeholder: "Your name",
                            autocapitalization: .words,
                            textContentType: .name
                        )
                    }

                    authField(
                        title: "Email",
                        text: $email,
                        field: .email,
                        placeholder: "you@email.com",
                        keyboard: .emailAddress,
                        textContentType: .username
                    )

                    VStack(alignment: .leading, spacing: VS.Spacing.xs) {
                        Text("Password")
                            .font(VS.TextStyle.caption(.medium))
                            .foregroundStyle(VS.Color.textTertiary)

                        HStack {
                            Group {
                                if showPassword {
                                    TextField("", text: $password)
                                } else {
                                    SecureField("", text: $password)
                                }
                            }
                            .focused($focusedField, equals: .password)
                            .textContentType(showingSignUp ? .newPassword : .password)
                            .font(VS.TextStyle.bodyLarge())
                            .foregroundStyle(VS.Color.textPrimary)

                            Button {
                                showPassword.toggle()
                            } label: {
                                VSIcon(
                                    icon: showPassword ? .eyeSlash : .eye,
                                    size: 18,
                                    weight: .regular,
                                    tint: VS.Color.textTertiary
                                )
                            }
                        }
                        .vsInputField()
                    }
                }

                if !localError.isEmpty || auth.errorMessage != nil {
                    Text(localError.isEmpty ? (auth.errorMessage ?? "") : localError)
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.error)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let info = auth.infoMessage {
                    Text(info)
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.success)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    Task { await submit() }
                } label: {
                    HStack {
                        if auth.isLoading {
                            ProgressView().tint(VS.Color.navPill)
                        }
                        Text(emailPrimaryTitle)
                            .font(VS.TextStyle.title3(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, VS.Spacing.md)
                    .background(VS.Color.accent)
                    .foregroundStyle(VS.Color.navPill)
                    .clipShape(RoundedRectangle(cornerRadius: VS.Radius.card, style: .continuous))
                }
                .disabled(auth.isLoading)
                .buttonStyle(ScaleButtonStyle())

                if !showingSignUp {
                    Button("Forgot password?") {
                        resetEmail = email
                        resetError = ""
                        resetSuccess = false
                        showForgot = true
                    }
                    .font(VS.TextStyle.callout(.medium))
                    .foregroundStyle(VS.Color.textSecondary)
                    .frame(maxWidth: .infinity)
                }

                if !isLinkingExistingAccount {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            isSignUp.toggle()
                            localError = ""
                            auth.clearErrorMessages()
                        }
                    } label: {
                        HStack(spacing: VS.Spacing.xxs) {
                            Text(showingSignUp ? "Already have an account?" : "Don't have an account?")
                                .foregroundStyle(VS.Color.textTertiary)
                            Text(showingSignUp ? "Sign In" : "Sign Up")
                                .foregroundStyle(VS.Color.accentInk)
                                .fontWeight(.semibold)
                        }
                        .font(VS.TextStyle.callout())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, VS.Spacing.md)
                } else {
                    Button("Cancel linking") {
                        auth.clearPendingLink()
                        localError = ""
                    }
                    .font(VS.TextStyle.callout(.medium))
                    .foregroundStyle(VS.Color.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, VS.Spacing.md)
                }

                LegalLinksRow { legalDocument = $0 }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, VS.Spacing.xl)
            }
            .padding(.horizontal, VS.Spacing.roomy)
        }
        .veloseetePage()
        .sheet(isPresented: $showForgot) {
            forgotSheet
        }
        .sheet(item: $legalDocument) { doc in
            LegalDocumentView(document: doc)
        }
        .onAppear {
            if let pending = auth.pendingLinkEmail, email.isEmpty {
                email = pending
            }
        }
        .onChange(of: auth.pendingLinkEmail) { _, pending in
            guard let pending else { return }
            isSignUp = false
            if email.isEmpty { email = pending }
        }
    }

    private var emailPrimaryTitle: String {
        if isLinkingExistingAccount {
            return "Sign in & link"
        }
        return showingSignUp ? "Sign Up" : "Sign In"
    }

    private var socialButtons: some View {
        VStack(spacing: VS.Spacing.sm) {
            SignInWithAppleButton(showingSignUp ? .signUp : .signIn) { request in
                appleNonceHash = auth.startAppleSignIn()
                request.requestedScopes = [.fullName, .email]
                request.nonce = appleNonceHash
            } onCompletion: { result in
                Task { await handleApple(result) }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 52)
            .clipShape(RoundedRectangle(cornerRadius: VS.Radius.card, style: .continuous))
            .disabled(auth.isLoading || isLinkingExistingAccount)

            Button {
                Task { await handleGoogle() }
            } label: {
                HStack(spacing: VS.Spacing.snug) {
                    Image(systemName: "g.circle.fill")
                        .font(VS.TextStyle.Symbol.xxl(.semibold))
                    Text("Continue with Google")
                        .font(VS.TextStyle.headline(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .foregroundStyle(VS.Color.textPrimary)
                .background(
                    RoundedRectangle(cornerRadius: VS.Radius.card, style: .continuous)
                        .fill(Color.vsInk(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: VS.Radius.card, style: .continuous)
                        .strokeBorder(VS.Color.divider, lineWidth: 1)
                )
            }
            .buttonStyle(ScaleButtonStyle())
            .disabled(auth.isLoading || isLinkingExistingAccount)
        }
    }

    private var pendingLinkBanner: some View {
        VStack(alignment: .leading, spacing: VS.Spacing.tight) {
            Text("Link your existing account")
                .font(VS.TextStyle.subheadline(.semibold))
                .foregroundStyle(VS.Color.textPrimary)
            Text(
                auth.pendingLinkEmail.map {
                    "Sign in with the email password for \($0). Apple or Google will attach after you sign in."
                } ?? "Sign in with your email and password below. Apple or Google will attach after you sign in."
            )
            .font(VS.TextStyle.caption())
            .foregroundStyle(VS.Color.textSecondary)
        }
        .padding(VS.Spacing.row)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VS.Color.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: VS.Radius.chip, style: .continuous))
    }

    private var forgotSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: VS.Spacing.md) {
                Text("Reset password")
                    .font(VS.TextStyle.title2(.semibold))
                Text("We'll send a reset link to your email.")
                    .font(VS.TextStyle.callout())
                    .foregroundStyle(VS.Color.textSecondary)

                authField(
                    title: "Email",
                    text: $resetEmail,
                    field: .reset,
                    placeholder: "you@email.com",
                    keyboard: .emailAddress,
                    textContentType: .emailAddress
                )

                if !resetError.isEmpty {
                    Text(resetError)
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.error)
                }

                if resetSuccess {
                    Text("Check your inbox for the reset link.")
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.success)
                }

                Button {
                    Task { await sendPasswordReset() }
                } label: {
                    Text(auth.isLoading ? "Sending…" : "Send reset link")
                        .font(VS.TextStyle.headline(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, VS.Spacing.row)
                        .background(VS.Color.accent)
                        .foregroundStyle(VS.Color.navPill)
                        .clipShape(RoundedRectangle(cornerRadius: VS.Radius.chip, style: .continuous))
                }
                .disabled(auth.isLoading)

                Spacer()
            }
            .padding(VS.Spacing.roomy)
            .veloseetePage()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ModalCloseButton { showForgot = false }
                }
            }
        }
        .presentationDetents([.medium])
        .veloseeteSheet()
    }

    private func authField(
        title: String,
        text: Binding<String>,
        field: Field,
        placeholder: String,
        keyboard: UIKeyboardType = .default,
        autocapitalization: TextInputAutocapitalization = .never,
        textContentType: UITextContentType? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: VS.Spacing.xs) {
            Text(title)
                .font(VS.TextStyle.caption(.medium))
                .foregroundStyle(VS.Color.textTertiary)

            TextField(placeholder, text: text)
                .focused($focusedField, equals: field)
                .keyboardType(keyboard)
                .textInputAutocapitalization(autocapitalization)
                .textContentType(textContentType)
                .autocorrectionDisabled()
                .font(VS.TextStyle.bodyLarge())
                .foregroundStyle(VS.Color.textPrimary)
                .vsInputField()
        }
    }

    private func handleApple(_ result: Result<ASAuthorization, Error>) async {
        localError = ""
        switch result {
        case .success(let authorization):
            do {
                try await auth.completeAppleSignIn(authorization: authorization)
            } catch {
                applyLinkCollision(from: error)
                if localError.isEmpty, let message = auth.errorMessage {
                    localError = message
                }
            }
        case .failure(let error):
            let ns = error as NSError
            if ns.code == ASAuthorizationError.canceled.rawValue { return }
            localError = error.localizedDescription
        }
    }

    private func handleGoogle() async {
        localError = ""
        do {
            try await auth.signInWithGoogle()
        } catch {
            applyLinkCollision(from: error)
            if localError.isEmpty, let message = auth.errorMessage {
                localError = message
            }
        }
    }

    private func applyLinkCollision(from error: Error) {
        if case AuthServiceError.needsLinkWithExistingAccount(let pending) = error {
            isSignUp = false
            if let pending, email.isEmpty {
                email = pending
            }
        }
    }

    private func sendPasswordReset() async {
        resetError = ""
        resetSuccess = false
        let trimmed = resetEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidEmail(trimmed) else {
            resetError = "Enter a valid email address."
            return
        }
        do {
            try await auth.resetPassword(email: trimmed)
            resetSuccess = true
        } catch {
            resetError = auth.errorMessage ?? "Could not send reset email."
        }
    }

    private func submit() async {
        localError = ""
        auth.clearErrorMessages()
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidEmail(trimmedEmail) else {
            localError = "Please enter a valid email address."
            return
        }
        guard !password.isEmpty else {
            localError = "Please enter your password."
            return
        }

        if showingSignUp {
            let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else {
                localError = "Please enter your name."
                return
            }
            guard password.count >= 6 else {
                localError = "Password must be at least 6 characters long."
                return
            }
            do {
                try await auth.signUp(email: trimmedEmail, password: password, displayName: name)
            } catch {
                localError = auth.errorMessage ?? error.localizedDescription
            }
        } else {
            do {
                try await auth.signIn(email: trimmedEmail, password: password)
            } catch {
                localError = auth.errorMessage ?? error.localizedDescription
            }
        }
    }

    private static func isValidEmail(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 5, trimmed.contains("@") else { return false }
        // Practical client check; Firebase still validates on the server.
        let pattern = #"^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$"#
        return trimmed.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
