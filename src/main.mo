import Time "mo:base/Time";
import HashMap "mo:base/HashMap";
import Text "mo:base/Text";
import Nat "mo:base/Nat";
import Hash "mo:base/Hash";
import Array "mo:base/Array";

persistent actor Recruitment {

  // Types
  type UserId = Nat;
  type JobId  = Nat;

  type UserRecord = {
    userId       : UserId;
    identityHash : Text;
    registeredAt : Int;
    faceVerified : Bool;
  };

  type JobRecord = {
    jobId     : JobId;
    jobHash   : Text;
    positions : Nat;
    deadline  : Int;
    postedAt  : Int;
  };

  type ExamRecord = {
    userId        : UserId;
    jobId         : JobId;
    score         : Nat;
    antiCheatHash : Text;
    cheatScore    : Nat;
    outcome       : Text;
    submittedAt   : Int;
  };

  type InterviewRecord = {
    userId         : UserId;
    jobId          : JobId;
    score          : Nat;
    transcriptHash : Text;
    completedAt    : Int;
  };

  type HiringResult = {
    jobId       : JobId;
    winnerIds   : [UserId];
    finalScores : [Nat];
    declaredAt  : Int;
  };

  // Helper hash functions
  func natHash(n: Nat): Hash.Hash {
    return Text.hash(Nat.toText(n));
  };

  // State
  transient var users         = HashMap.HashMap<Nat, UserRecord>(16, Nat.equal, natHash);
  transient var credentials   = HashMap.HashMap<Text, Text>(64, Text.equal, Text.hash);
  transient var companies     = HashMap.HashMap<Nat, Text>(16, Nat.equal, natHash);
  transient var jobs          = HashMap.HashMap<Nat, JobRecord>(16, Nat.equal, natHash);
  transient var applications  = HashMap.HashMap<Text, Int>(64, Text.equal, Text.hash);
  transient var examResults   = HashMap.HashMap<Text, ExamRecord>(64, Text.equal, Text.hash);
  transient var interviews    = HashMap.HashMap<Text, InterviewRecord>(64, Text.equal, Text.hash);
  transient var hiringResults = HashMap.HashMap<Nat, HiringResult>(16, Nat.equal, natHash);

  func compositeKey(a: Nat, b: Nat) : Text { Nat.toText(a) # ":" # Nat.toText(b) };
  func credKey(userId: Nat, docType: Text) : Text { Nat.toText(userId) # ":" # docType };

  // User Methods
  public func registerUser(userId: Nat, identityHash: Text) : async Bool {
    users.put(userId, { userId; identityHash; registeredAt = Time.now(); faceVerified = false });
    true
  };

  public func setFaceVerified(userId: Nat) : async Bool {
    switch (users.get(userId)) {
      case null false;
      case (?u) { users.put(userId, { u with faceVerified = true }); true };
    }
  };

  public query func getUser(userId: Nat) : async ?UserRecord { users.get(userId) };

  // Credential Methods
  public func storeCredential(userId: Nat, docType: Text, fileHash: Text) : async Bool {
    credentials.put(credKey(userId, docType), fileHash); true
  };

  public query func verifyCredential(userId: Nat, docType: Text, fileHash: Text) : async Bool {
    switch (credentials.get(credKey(userId, docType))) {
      case null false;
      case (?stored) stored == fileHash;
    }
  };

  // Company Methods
  public func approveCompany(companyId: Nat, companyHash: Text) : async Bool {
    companies.put(companyId, companyHash); true
  };

  public query func isCompanyApproved(companyId: Nat) : async Bool {
    switch (companies.get(companyId)) { case null false; case (_) true }
  };

  // Job Methods
  public func sealJob(jobId: Nat, jobHash: Text, positions: Nat, deadline: Int) : async Bool {
    jobs.put(jobId, { jobId; jobHash; positions; deadline; postedAt = Time.now() }); true
  };

  public query func getJob(jobId: Nat) : async ?JobRecord { jobs.get(jobId) };

  // Application Methods
  public func logApplication(userId: Nat, jobId: Nat) : async Bool {
    applications.put(compositeKey(userId, jobId), Time.now()); true
  };

  public query func hasApplied(userId: Nat, jobId: Nat) : async Bool {
    switch (applications.get(compositeKey(userId, jobId))) { case null false; case (_) true }
  };

  // Exam Methods
  public func recordExam(userId: Nat, jobId: Nat, score: Nat, antiCheatHash: Text, cheatScore: Nat, outcome: Text) : async Bool {
    examResults.put(compositeKey(userId, jobId), { userId; jobId; score; antiCheatHash; cheatScore; outcome; submittedAt = Time.now() }); true
  };

  public query func getExamResult(userId: Nat, jobId: Nat) : async ?ExamRecord {
    examResults.get(compositeKey(userId, jobId))
  };

  // Interview Methods
  public func recordInterview(userId: Nat, jobId: Nat, score: Nat, transcriptHash: Text) : async Bool {
    interviews.put(compositeKey(userId, jobId), { userId; jobId; score; transcriptHash; completedAt = Time.now() }); true
  };

  public query func getInterview(userId: Nat, jobId: Nat) : async ?InterviewRecord {
    interviews.get(compositeKey(userId, jobId))
  };

  // Hiring Result Methods
  public func declareWinners(jobId: Nat, winnerIds: [Nat], finalScores: [Nat]) : async Bool {
    hiringResults.put(jobId, { jobId; winnerIds; finalScores; declaredAt = Time.now() }); true
  };

  public query func getHiringResult(jobId: Nat) : async ?HiringResult {
    hiringResults.get(jobId)
  };

  public query func isWinner(userId: Nat, jobId: Nat) : async Bool {
    switch (hiringResults.get(jobId)) {
      case null false;
      case (?r) {
        switch (Array.find<Nat>(r.winnerIds, func(id) { id == userId })) {
          case null false;
          case (_) true;
        }
      };
    }
  };
}
