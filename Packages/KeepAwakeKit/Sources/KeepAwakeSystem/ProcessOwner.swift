import Darwin

/// Propriétaire d'un processus, lu auprès du noyau.
enum ProcessOwner {
    /// Identifiant de l'utilisateur du processus `pid`, `nil` s'il n'existe pas ou si la lecture est refusée.
    static func userID(of pid: pid_t) -> uid_t? {
        guard pid >= 0 else { return nil }
        var query = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        guard sysctl(&query, u_int(query.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
        return info.kp_eproc.e_ucred.cr_uid
    }
}
