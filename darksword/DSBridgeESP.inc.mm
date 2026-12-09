// DSBridgeESP.inc.mm — shared-page kernel memory reader + AOV hosted overlay.
// Included by DSBridge.mm.
//
// Hạ tầng dùng chung (Fl0rkFF style): vm region cache, shared-page cache qua
// vmmapremotepage, read/write helpers, Mach-O main-image identity. Reader AOV
// nằm ở DSBridgeLienQuan.inc.mm; file này giữ hosted overlay và render loop.

#import "KGVNHeroIcons/Herolib.h"
#import "KGVNHeroIcons/SummonerIcon.h"
#import "KGVNHeroIcons/SkillIcon.h"

static UIImage *g_dslqSummonerIconCache[18] = {};
static NSMutableDictionary<NSNumber *, UIImage *> *g_dslqSkillIconCache = nil;

static UIImage *DSLQSkillIconForHeroCached(uint32_t configId, int skillIndex) {
    if (configId == 0 || skillIndex < 0 || skillIndex >= 3) return nil;
    if (!g_dslqSkillIconCache) {
        g_dslqSkillIconCache = [[NSMutableDictionary alloc] init];
    }
    NSNumber *key = @(((uint64_t)configId << 2) | (uint64_t)skillIndex);
    UIImage *cached = g_dslqSkillIconCache[key];
    if (!cached) {
        cached = DSLQSkillIconForHero(configId, skillIndex);
        if (cached) g_dslqSkillIconCache[key] = cached;
    }
    return cached;
}

static UIImage *DSLQSummonerIconForTypeCached(uint8_t type) {
    if (type >= 18) return nil;
    if (!g_dslqSummonerIconCache[type])
        g_dslqSummonerIconCache[type] = DSLQSummonerIconForType(type);
    return g_dslqSummonerIconCache[type];
}

static BOOL DSLQSummonerKnownType(uint8_t type) {
    switch (type) {
        case 2: case 3: case 5: case 6: case 7: case 8:
        case 9: case 10: case 11: case 12: case 16:
            return YES;
        default:
            return NO;
    }
}

static uint8_t DSLQSummonerResolvedType(uint32_t skillId, uint8_t reported) {
    // The game's bSkillType can disagree with the actual spell for slot 4.
    // Smite IDs are authoritative (also seen as 31080xxx on some builds).
    int32_t normalized = (int32_t)skillId > 3100000
        ? (int32_t)skillId - 3100000 : (int32_t)skillId;
    if (normalized == 80104 || normalized == 80116) return 2;
    return reported;
}

static NSString *DSLQSummonerNameForType(uint8_t type) {
    switch (type) {
        case 2: case 3: return @"Trừng trị";
        case 8: return @"Cấp cứu";
        case 5: return @"Tốc hành";
        case 6: return @"Bộc phá";
        case 7: return @"Gầm thét";
        case 9: return @"Suy nhược";
        case 10: return @"Ngất ngư";
        case 11: return @"Thanh tẩy";
        case 12: case 16: return @"Tốc biến";
        default: return nil;
    }
}

static BOOL ds_debug_user_address(uint64_t address) {
    return address >= 0x100000000ULL && address < 0x1600000000ULL;
}

typedef struct {
    uint64_t start;
    uint64_t end;
    uint64_t entryAddress;
} DSDebugVMRegion;

enum class DSDebugShmemOwner : uint8_t {
    None = 0,
    LienQuan = 1,
};

// Mapper ownership is confined to ds_bridge_queue. Only the epoch is read by
// the display thread, so publications can reject spans from an old target.
static DSDebugShmemOwner g_debugShmemOwner = DSDebugShmemOwner::None;
static pid_t g_debugShmemPid = 0;
static uint64_t g_debugShmemOwnerVmMap = 0;
static std::atomic<uint64_t> g_debugShmemEpoch(1);

static bool ds_debug_shmem_target_matches(DSDebugShmemOwner owner, pid_t pid,
                                          uint64_t vmMap) {
    return owner != DSDebugShmemOwner::None &&
           g_debugShmemOwner == owner && g_debugShmemPid == pid && pid > 0 &&
           g_debugShmemOwnerVmMap == vmMap && vmMap != 0;
}

static uint64_t ds_debug_shmem_epoch(void) {
    return g_debugShmemEpoch.load(std::memory_order_acquire);
}
static std::vector<DSDebugVMRegion> g_debugVMRegions;
static uint64_t g_debugVMRegionsMap = 0;
static pid_t g_debugVMRegionsPid = 0;
static CFAbsoluteTime g_debugVMRegionsBuiltAt = 0;
static CFAbsoluteTime g_debugVMRegionsLastForcedAt = 0;
static uint32_t g_debugVMRegionEntryCount = 0;
// The vector above is swapped in from a background rebuild queue; every access
// goes through this lock. Generation rejects rebuild results that were started
// before a flush/reset (their entries belong to a dead topology).
static os_unfair_lock g_debugVMRegionsLock = OS_UNFAIR_LOCK_INIT;
static uint64_t g_debugVMRegionsGeneration = 0;
static BOOL g_debugVMRegionsRebuildQueued = NO;

static void ds_debug_vm_regions_reset(void) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    g_debugVMRegions.clear();
    g_debugVMRegionsMap = 0;
    g_debugVMRegionsPid = 0;
    g_debugVMRegionsBuiltAt = 0;
    g_debugVMRegionsLastForcedAt = 0;
    g_debugVMRegionEntryCount = 0;
    g_debugVMRegionsGeneration++;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
}

// Walk the target vm_map entry list into a fresh vector. Runs WITHOUT the
// regions lock so a background queue can absorb the multi-millisecond
// kernel-read burst while the ESP reader keeps using the last good index.
// ds_kread* is mutex-serialized per primitive call, so the reader only ever
// waits one call, never the whole walk.
static BOOL ds_debug_vm_regions_walk(uint64_t vmMap,
                                     std::vector<DSDebugVMRegion> *out,
                                     uint32_t *outEntryCount) {
    if (!vmMap || !off_vm_map_hdr || !off_vm_map_header_links_next ||
        !off_vm_map_header_nentries || !off_vm_map_entry_links_next) {
        return NO;
    }
    std::vector<DSDebugVMRegion> regions;
    uint32_t nentries = 0;
    @try {
        uint64_t header = vmMap + off_vm_map_hdr;
        nentries = ds_kread32(header + off_vm_map_header_nentries);
        uint64_t entry = ds_kreadptr(header + off_vm_map_header_links_next);
        // Long-running game sessions can exceed 9,000 entries after loading
        // gameplay assets. Keep enough headroom to cover the active heap.
        uint32_t limit = MIN(nentries, (uint32_t)16384);
        regions.reserve(limit);
        for (uint32_t index = 0; ds_isvalid(entry) && index < limit; index++) {
            uint64_t range[2] = {0, 0};
            ds_kreadbuf(entry + 0x10, range, sizeof(range));
            if (range[1] > range[0] && ds_debug_user_address(range[0]) &&
                ds_debug_user_address(range[1] - 1)) {
                regions.push_back({range[0], range[1], entry});
            }
            uint64_t next = ds_kreadptr(entry + off_vm_map_entry_links_next);
            if (!ds_isvalid(next) || next == entry) break;
            entry = next;
        }
    } @catch (__unused NSException *exception) {
        return NO;
    }
    if (regions.empty()) return NO;
    out->swap(regions);
    if (outEntryCount) *outEntryCount = nentries;
    return YES;
}

// Synchronous build — attach path only (once per target lifetime), where a
// one-time stall is acceptable and the reader has nothing to show yet anyway.
static BOOL ds_debug_vm_regions_rebuild(uint64_t vmMap, pid_t pid, BOOL forced) {
    (void)forced;
    std::vector<DSDebugVMRegion> regions;
    uint32_t nentries = 0;
    if (!ds_debug_vm_regions_walk(vmMap, &regions, &nentries)) return NO;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    g_debugVMRegions.swap(regions);
    g_debugVMRegionsMap = vmMap;
    g_debugVMRegionsPid = pid;
    g_debugVMRegionsBuiltAt = CFAbsoluteTimeGetCurrent();
    g_debugVMRegionEntryCount = nentries;
    g_debugVMRegionsGeneration++;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return YES;
}

static dispatch_queue_t ds_debug_regions_queue(void) {
    static dispatch_queue_t queue = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.darkspeed.aov.vmregions",
                                      DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

// Hot-path policy: NEVER walk the target vm_map on the reader queue. A large
// map walk can freeze the serial reader for tens-to-hundreds of milliseconds
// when the game maps a fresh region mid-match. A miss fails the current read
// and refreshes the index asynchronously here.
static void ds_debug_vm_regions_request_async(uint64_t vmMap, pid_t pid) {
    if (!vmMap || !pid) return;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    if (g_debugVMRegionsRebuildQueued ||
        now - g_debugVMRegionsLastForcedAt < 1.0) {
        os_unfair_lock_unlock(&g_debugVMRegionsLock);
        return;
    }
    g_debugVMRegionsRebuildQueued = YES;
    g_debugVMRegionsLastForcedAt = now;
    uint64_t generation = g_debugVMRegionsGeneration;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);

    dispatch_async(ds_debug_regions_queue(), ^{
        std::vector<DSDebugVMRegion> regions;
        uint32_t nentries = 0;
        BOOL ok = ds_debug_vm_regions_walk(vmMap, &regions, &nentries);
        os_unfair_lock_lock(&g_debugVMRegionsLock);
        g_debugVMRegionsRebuildQueued = NO;
        if (ok && generation == g_debugVMRegionsGeneration) {
            g_debugVMRegions.swap(regions);
            g_debugVMRegionsMap = vmMap;
            g_debugVMRegionsPid = pid;
            g_debugVMRegionsBuiltAt = CFAbsoluteTimeGetCurrent();
            g_debugVMRegionEntryCount = nentries;
            g_debugVMRegionsGeneration++;
        }
        os_unfair_lock_unlock(&g_debugVMRegionsLock);
    });
}

// The vm_map walk preserves address order. Binary search keeps a page miss
// from scanning thousands of regions while holding the shared lock.
static int ds_debug_vm_region_index_locked(uint64_t address, uint64_t endAddress) {
    size_t low = 0;
    size_t high = g_debugVMRegions.size();
    while (low < high) {
        size_t mid = low + (high - low) / 2;
        if (g_debugVMRegions[mid].end <= address) low = mid + 1;
        else high = mid;
    }
    if (low >= g_debugVMRegions.size()) return -1;
    const DSDebugVMRegion &region = g_debugVMRegions[low];
    return address >= region.start && endAddress < region.end ? (int)low : -1;
}

static BOOL ds_debug_vm_regions_contains(uint64_t address, uint64_t endAddress) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    BOOL found = ds_debug_vm_region_index_locked(address, endAddress) >= 0;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return found;
}

static uint64_t ds_debug_vm_region_entry(uint64_t address, uint64_t endAddress) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    int index = ds_debug_vm_region_index_locked(address, endAddress);
    uint64_t entryAddress = index >= 0 ? g_debugVMRegions[(size_t)index].entryAddress : 0;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return entryAddress;
}

static BOOL ds_debug_address_mapped(uint64_t vmMap, uint64_t address, size_t length) {
    if (!vmMap || length == 0 || !ds_debug_user_address(address)) return NO;
    uint64_t endAddress = address + (uint64_t)length - 1ULL;
    if (endAddress < address || !ds_debug_user_address(endAddress)) return NO;
    if (!off_vm_map_hdr || !off_vm_map_header_links_next ||
        !off_vm_map_header_nentries || !off_vm_map_entry_links_next) {
        return YES;
    }

    // Index lookup only. Any miss (stale target or genuinely new region) defers
    // to a background rebuild and fails this frame — the reader must never eat
    // a vm_map walk mid-match.
    BOOL stale;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    stale = g_debugVMRegionsMap != vmMap ||
            g_debugVMRegionsPid != g_debugShmemPid;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    if (stale) {
        ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
        return NO;
    }
    if (ds_debug_vm_regions_contains(address, endAddress)) return YES;
    ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
    return NO;
}

static void ds_debug_release_shmem(struct vmshmem shmem) {
    // Intentionally leak everything: deallocating the named entry makes the
    // kernel tear down a vm_map_entry we crafted to point at the target's
    // vm_object. If the target already died, that teardown dereferences a
    // freed object → kernel panic (this was the quit-game panic). The leaked
    // port + pinned object cost a few KB each and vanish on reboot.
    (void)shmem;
}

// Release path for when the target process is VERIFIED alive: the crafted
// vm_map_entry teardown then references a live vm_object, which is exactly
// the normal named-entry teardown path — safe. Use this to keep the pinned
// page/port footprint from growing forever across matches and toggles.
static void ds_debug_release_shmem_live(struct vmshmem shmem) {
    // Keep crafted vm_named_entry / mapped pages pinned instead of tearing them
    // down mid-run: vmcreateshmemwithobj() modifies vm_object->ref_count via
    // non-atomic kread/kwrite and swaps a named entry's vm_map_entry in kernel
    // memory, so deallocating it while the app/kernel runs can trigger a
    // delayed zalloc/vm_object panic minutes or hours later.
    (void)shmem;
}

// Kernel proc address of the cached AOV target, set by the attach path.
// Lets the alive check read one word instead of walking the whole allproc
// list (hundreds of KRW round trips) on every flush.
static uint64_t g_debugShmemProc = 0;

// Userspace liveness probe with NO kernel reads. This gate is mandatory
// before any kread of a cached proc address: a cached proc points into the
// proc_task zone, and after the target exits zalloc GC can return the whole
// page to the VM under memory pressure. Reading it then faults inside the
// ICMPv6 copy path -> kernel data abort (panic log: "Zone: proc_task,
// use-after-free"). kill(pid, 0) never dereferences our cached pointer.
static BOOL ds_pid_alive_userspace(pid_t pid) {
    if (pid <= 0) return NO;
    return (kill(pid, 0) == 0 || errno == EPERM) ? YES : NO;
}

// True only when the cached target still resolves to a live proc. The pid
// must be alive in userspace first; only then is one kread of p_pid at the
// cached proc address allowed. A reused slot yields a mismatched pid. Falls
// back to the full walk only when no proc address is cached.
static BOOL ds_debug_target_alive(void) {
    pid_t pid = g_debugShmemPid;
    if (!pid || !ds_is_ready()) return NO;
    if (!ds_pid_alive_userspace(pid)) return NO;
    if (ds_isvalid(g_debugShmemProc) && off_proc_p_pid) {
        return ds_kread32(g_debugShmemProc + off_proc_p_pid) == (uint32_t)pid ? YES : NO;
    }
    uint64_t proc = procbypid(pid);
    return ds_isvalid(proc) ? YES : NO;
}

// Called before any live-release unmap so the reader can drop pins pointing
// into the cache (clears the camera source under its own lock, which is also
// the lock held while memcpy'ing it -> race-free).
static void (*g_debugPreUnmapHook)(void) = NULL;
static void ds_debug_set_pre_unmap_hook(void (*hook)(void)) {
    g_debugPreUnmapHook = hook;
}

// Fl0rkFF-style shared-page cache. vmmapremotepage() performs kernel WRITES
// (vm_object refcount++, crafted zone element) on every call; hundreds of
// those per second while the target mutates its vm_map corrupt kernel zone
// memory and panic the device a few minutes later. Map each page at most once
// per target topology generation; per-tick reads then become plain local
// memcpy. Keep enough mappings for a complete match working set so active
// pages do not churn through repeated evict+remap cycles.
#define DS_DEBUG_SHMEM_SLOTS 2048
static struct {
    uint64_t vmMap;
    uint64_t pageAddress;
    struct vmshmem shmem;
    uint64_t tick;
    uint32_t pinCount;
} g_debugShmemCache[DS_DEBUG_SHMEM_SLOTS];
static uint64_t g_debugShmemTick = 0;
static int g_debugShmemCount = 0;
static std::unordered_map<uint64_t, int> g_debugShmemIndex;

static void ds_debug_shmem_flush_ex(BOOL targetAlive) {
    // Clear every published span even when the dead target's mappings must be
    // leaked. A leaked local address is still the wrong process generation.
    if (g_debugPreUnmapHook) g_debugPreUnmapHook();
    for (int index = 0; index < DS_DEBUG_SHMEM_SLOTS; index++) {
        if (g_debugShmemCache[index].shmem.used) {
            if (targetAlive) {
                ds_debug_release_shmem_live(g_debugShmemCache[index].shmem);
            } else {
                ds_debug_release_shmem(g_debugShmemCache[index].shmem);
            }
        }
        g_debugShmemCache[index].vmMap = 0;
        g_debugShmemCache[index].pageAddress = 0;
        g_debugShmemCache[index].shmem = (struct vmshmem){0};
        g_debugShmemCache[index].tick = 0;
        g_debugShmemCache[index].pinCount = 0;
    }
    g_debugShmemTick = 0;
    g_debugShmemOwner = DSDebugShmemOwner::None;
    g_debugShmemPid = 0;
    g_debugShmemOwnerVmMap = 0;
    g_debugShmemProc = 0;
    g_debugShmemCount = 0;
    g_debugShmemIndex.clear();
    ds_debug_vm_regions_reset();
    g_debugShmemEpoch.fetch_add(1, std::memory_order_acq_rel);
}

// Claiming a different backend/process invalidates every mapping and live span
// from the previous owner. Callers rebuild the VM-region index after a claim.
static bool ds_debug_shmem_claim_target(DSDebugShmemOwner owner, pid_t pid,
                                        uint64_t proc, uint64_t vmMap) {
    if (owner == DSDebugShmemOwner::None || pid <= 0 ||
        !ds_isvalid(proc) || !ds_isvalid(vmMap)) {
        return false;
    }
    if (ds_debug_shmem_target_matches(owner, pid, vmMap)) {
        g_debugShmemProc = proc;
        return true;
    }

    BOOL previousTargetAlive = ds_debug_target_alive();
    ds_debug_shmem_flush_ex(previousTargetAlive);
    g_debugShmemOwner = owner;
    g_debugShmemPid = pid;
    g_debugShmemOwnerVmMap = vmMap;
    g_debugShmemProc = proc;
    return true;
}

static void ds_debug_shmem_release_owner(DSDebugShmemOwner owner,
                                         BOOL targetAlive) {
    if (owner == DSDebugShmemOwner::None || g_debugShmemOwner != owner) return;
    ds_debug_shmem_flush_ex(targetAlive);
}

// UE replaces large parts of its heap while moving between lobby/map worlds.
// The process and vm_map survive, but a user virtual page can now refer to a
// different vm_object. Cached shared mappings are tied to the old object, so
// forget them at a known topology boundary while keeping the current target.
// The target is alive here (same pid, verified this tick), so flush WITH
// release — this is what bounds the pin/leak footprint across matches.
static void ds_debug_shmem_invalidate_target_pages(void) {
    DSDebugShmemOwner targetOwner = g_debugShmemOwner;
    pid_t targetPid = g_debugShmemPid;
    uint64_t targetVmMap = g_debugShmemOwnerVmMap;
    uint64_t targetProc = g_debugShmemProc;
    BOOL alive = ds_debug_target_alive();
    ds_debug_shmem_flush_ex(alive);
    g_debugShmemOwner = targetOwner;
    g_debugShmemPid = targetPid;
    g_debugShmemOwnerVmMap = targetVmMap;
    g_debugShmemProc = targetProc;
}

static uint64_t ds_debug_map_page(uint64_t vmMap, uint64_t pageAddress) {
    if (!ds_isvalid(vmMap) || !ds_debug_user_address(pageAddress)) return 0;
    if (g_debugShmemOwner == DSDebugShmemOwner::None ||
        g_debugShmemOwnerVmMap != vmMap || !g_debugShmemPid) return 0;

    if (g_debugShmemIndex.bucket_count() < DS_DEBUG_SHMEM_SLOTS) {
        g_debugShmemIndex.reserve(DS_DEBUG_SHMEM_SLOTS);
    }
    g_debugShmemTick++;
    auto cached = g_debugShmemIndex.find(pageAddress);
    if (cached != g_debugShmemIndex.end()) {
        int index = cached->second;
        if (index >= 0 && index < g_debugShmemCount &&
            g_debugShmemCache[index].shmem.used &&
            g_debugShmemCache[index].vmMap == vmMap &&
            g_debugShmemCache[index].pageAddress == pageAddress) {
            g_debugShmemCache[index].tick = g_debugShmemTick;
            return g_debugShmemCache[index].shmem.localAddress;
        }
        g_debugShmemIndex.erase(cached);
    }

    // One-time per page: the mapping check plus the vm_object craft. The walk
    // and the kernel writes must not race a dying target — the reader proves
    // the pid at the start of every tick; never map without a live target.
    if (!g_debugShmemPid) return 0;
    if (!ds_debug_address_mapped(vmMap, pageAddress, PAGE_SIZE)) return 0;
    uint64_t entryAddress = ds_debug_vm_region_entry(
        pageAddress, pageAddress + (uint64_t)PAGE_SIZE - 1ULL);
    if (!entryAddress) return 0;

    int slot = -1;
    BOOL appendedSlot = NO;
    if (g_debugShmemCount < DS_DEBUG_SHMEM_SLOTS) {
        slot = g_debugShmemCount++;
        appendedSlot = YES;
    } else {
        uint64_t oldestTick = UINT64_MAX;
        for (int index = 0; index < g_debugShmemCount; index++) {
            if (!g_debugShmemCache[index].shmem.used) {
                slot = index;
                break;
            }
            // Never evict a page with a live display-thread lease.
            if (g_debugShmemCache[index].pinCount != 0) continue;
            if (g_debugShmemCache[index].tick <= oldestTick) {
                oldestTick = g_debugShmemCache[index].tick;
                slot = index;
            }
        }
    }
    if (slot < 0) return 0;

    // Use the entry captured by the region-index pass. Calling the legacy
    // vmmapremotepage() here would walk up to 9,000 kernel entries again for
    // every newly observed pawn/mesh/bone page.
    struct vmshmem shmem = vmmapremotepagefromentry(entryAddress, pageAddress);
    if (!shmem.used || !shmem.localAddress) {
        // The target may have mutated its vm_map after the index was built.
        // Refresh the index in the background rather than re-walking it here
        // on the reader queue; this page maps on a later frame once it lands.
        ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
    }
    if (!shmem.used || !shmem.localAddress) {
        if (appendedSlot) g_debugShmemCount--;
        ds_debug_release_shmem(shmem);
        return 0;
    }
    if (g_debugShmemCache[slot].shmem.used) {
        auto indexed = g_debugShmemIndex.find(g_debugShmemCache[slot].pageAddress);
        if (indexed != g_debugShmemIndex.end() && indexed->second == slot) {
            g_debugShmemIndex.erase(indexed);
        }
        // Mid-match churn: the target is alive (attach validated this tick),
        // so actually release the mapping instead of leaking it. Without this,
        // every eviction past 1024 pages pins another vm_object + wired page
        // forever, and the footprint only stops growing at a jetsam/panic.
        ds_debug_release_shmem_live(g_debugShmemCache[slot].shmem);
    }
    g_debugShmemCache[slot].vmMap = vmMap;
    g_debugShmemCache[slot].pageAddress = pageAddress;
    g_debugShmemCache[slot].shmem = shmem;
    g_debugShmemCache[slot].tick = g_debugShmemTick;
    g_debugShmemCache[slot].pinCount = 0;
    g_debugShmemIndex[pageAddress] = slot;
    return shmem.localAddress;
}

// Acquire/release a long-lived page lease for a source published to another
// thread. All calls are bridge-queue confined; a stale-epoch release is a no-op
// because its slot was already cleared by the owner transition.
static uint64_t ds_debug_map_page_pinned(DSDebugShmemOwner owner,
                                         uint64_t vmMap,
                                         uint64_t pageAddress,
                                         uint64_t *epochOut) {
    if (owner == DSDebugShmemOwner::None || g_debugShmemOwner != owner ||
        g_debugShmemOwnerVmMap != vmMap) return 0;
    uint64_t localAddress = ds_debug_map_page(vmMap, pageAddress);
    if (!localAddress) return 0;
    auto cached = g_debugShmemIndex.find(pageAddress);
    if (cached == g_debugShmemIndex.end()) return 0;
    int index = cached->second;
    if (index < 0 || index >= g_debugShmemCount ||
        !g_debugShmemCache[index].shmem.used ||
        g_debugShmemCache[index].vmMap != vmMap ||
        g_debugShmemCache[index].pageAddress != pageAddress ||
        g_debugShmemCache[index].shmem.localAddress != localAddress ||
        g_debugShmemCache[index].pinCount == UINT32_MAX) {
        return 0;
    }
    g_debugShmemCache[index].pinCount++;
    if (epochOut) *epochOut = ds_debug_shmem_epoch();
    return localAddress;
}

static void ds_debug_unpin_page(DSDebugShmemOwner owner, uint64_t vmMap,
                                uint64_t epoch, uint64_t pageAddress) {
    if (owner == DSDebugShmemOwner::None || g_debugShmemOwner != owner ||
        g_debugShmemOwnerVmMap != vmMap ||
        epoch != ds_debug_shmem_epoch()) return;
    auto cached = g_debugShmemIndex.find(pageAddress);
    if (cached == g_debugShmemIndex.end()) return;
    int index = cached->second;
    if (index < 0 || index >= g_debugShmemCount ||
        !g_debugShmemCache[index].shmem.used ||
        g_debugShmemCache[index].vmMap != vmMap ||
        g_debugShmemCache[index].pageAddress != pageAddress ||
        g_debugShmemCache[index].pinCount == 0) return;
    g_debugShmemCache[index].pinCount--;
}

static BOOL ds_debug_read_bytes(uint64_t vmMap, uint64_t address, void *buffer, size_t length) {
    if (!vmMap || !address || !buffer || length == 0) return NO;

    @try {
    uint8_t *dst = (uint8_t *)buffer;
    uint64_t current = address;
    size_t remaining = length;
    const uint64_t pageSize = (uint64_t)PAGE_SIZE;
    const uint64_t pageMask = pageSize - 1ULL;

    while (remaining > 0) {
        if (!ds_debug_user_address(current)) return NO;

        uint64_t pageAddress = current & ~pageMask;
        uint64_t pageOffset = current & pageMask;
        size_t copySize = (size_t)MIN((uint64_t)remaining, pageSize - pageOffset);

        // Cached page mapping: no per-read vm_map walk, no kernel writes.
        uint64_t localPage = ds_debug_map_page(vmMap, pageAddress);
        if (!localPage) return NO;

        memcpy(dst, (const void *)(uintptr_t)(localPage + pageOffset), copySize);

        dst += copySize;
        current += copySize;
        remaining -= copySize;
    }

    return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

// Write counterpart of ds_debug_read_bytes. The shared-page mapping is created
// with VM_PROT_ALL, so RW heap pages of the target are writable straight
// through the local alias. Bridge-queue callers only; a read-only or unmapped
// page just fails the copy (or, for a genuinely RO object, must be caught by
// the caller's read-back verify).
static BOOL ds_debug_write_bytes(uint64_t vmMap, uint64_t address, const void *buffer, size_t length) {
    if (!vmMap || !address || !buffer || length == 0) return NO;

    @try {
    const uint8_t *src = (const uint8_t *)buffer;
    uint64_t current = address;
    size_t remaining = length;
    const uint64_t pageSize = (uint64_t)PAGE_SIZE;
    const uint64_t pageMask = pageSize - 1ULL;

    while (remaining > 0) {
        if (!ds_debug_user_address(current)) return NO;

        uint64_t pageAddress = current & ~pageMask;
        uint64_t pageOffset = current & pageMask;
        size_t copySize = (size_t)MIN((uint64_t)remaining, pageSize - pageOffset);

        uint64_t localPage = ds_debug_map_page(vmMap, pageAddress);
        if (!localPage) return NO;

        memcpy((void *)(uintptr_t)(localPage + pageOffset), src, copySize);

        src += copySize;
        current += copySize;
        remaining -= copySize;
    }

    return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

typedef struct {
    uint64_t address;
    void *buffer;
    size_t length;
    BOOL success;
} DSDebugReadRange;

// DarkSword scatter equivalent for the hot mesh/bone path. Resolve every
// target page first, then copy all ranges from the pinned local mappings. This
// keeps page-creation work out of the middle of a logical frame snapshot. The
// Reader ranges are <= one page and therefore span at most two target pages.
static BOOL ds_debug_read_list(uint64_t vmMap, DSDebugReadRange *ranges, size_t count) {
    if (!vmMap || !ranges || count == 0 || count > 128) return NO;
    struct PinnedRange {
        uint64_t first;
        uint64_t second;
        uint64_t firstPage;
        uint64_t secondPage;
        uint64_t epoch;
        size_t firstLength;
        size_t length;
    };
    // The reader batches are capped at 128 ranges. Keep this scratch storage
    // on the stack so the display-rate path never touches the heap allocator.
    PinnedRange pinned[128] = {};
    const uint64_t pageSize = (uint64_t)PAGE_SIZE;
    const uint64_t pageMask = pageSize - 1ULL;
    DSDebugShmemOwner owner = g_debugShmemOwner;
    BOOL allOK = YES;

    for (size_t i = 0; i < count; i++) {
        ranges[i].success = NO;
        uint64_t address = ranges[i].address;
        size_t length = ranges[i].length;
        if (!address || !ranges[i].buffer || length == 0 || length > PAGE_SIZE) {
            allOK = NO;
            continue;
        }
        uint64_t end = address + (uint64_t)length - 1ULL;
        if (end < address || !ds_debug_user_address(address) || !ds_debug_user_address(end)) {
            allOK = NO;
            continue;
        }
        uint64_t firstPage = address & ~pageMask;
        uint64_t lastPage = end & ~pageMask;
        uint64_t mapperEpoch = 0;
        uint64_t firstLocal = ds_debug_map_page_pinned(
            owner, vmMap, firstPage, &mapperEpoch);
        if (!firstLocal) {
            allOK = NO;
            continue;
        }
        size_t firstLength = MIN(length, (size_t)(pageSize - (address & pageMask)));
        uint64_t secondLocal = 0;
        if (lastPage != firstPage) {
            uint64_t secondEpoch = 0;
            secondLocal = ds_debug_map_page_pinned(
                owner, vmMap, lastPage, &secondEpoch);
            if (!secondLocal) {
                ds_debug_unpin_page(owner, vmMap, mapperEpoch, firstPage);
                allOK = NO;
                continue;
            }
            if (secondEpoch != mapperEpoch) {
                ds_debug_unpin_page(owner, vmMap, secondEpoch, lastPage);
                ds_debug_unpin_page(owner, vmMap, mapperEpoch, firstPage);
                allOK = NO;
                continue;
            }
        }
        pinned[i] = {firstLocal + (address & pageMask), secondLocal,
                     firstPage, lastPage != firstPage ? lastPage : 0,
                     mapperEpoch, firstLength, length};
    }

    std::atomic_thread_fence(std::memory_order_acquire);
    for (size_t i = 0; i < count; i++) {
        const PinnedRange &pin = pinned[i];
        if (!pin.first || pin.length == 0) continue;
        memcpy(ranges[i].buffer, (const void *)(uintptr_t)pin.first, pin.firstLength);
        size_t remaining = pin.length - pin.firstLength;
        if (remaining) {
            memcpy((uint8_t *)ranges[i].buffer + pin.firstLength,
                   (const void *)(uintptr_t)pin.second, remaining);
        }
        ranges[i].success = YES;
        ds_debug_unpin_page(owner, vmMap, pin.epoch, pin.firstPage);
        if (pin.secondPage) {
            ds_debug_unpin_page(owner, vmMap, pin.epoch, pin.secondPage);
        }
    }
    return allOK;
}

#pragma mark - Floating camera menu (hosted in SpringBoard, DarkSpeed pattern)

// Entry points implemented in DSBridgeLienQuan.inc.mm (included after this
// file); the menu below only drives them.
static bool ds_lq_camera_zoom_enabled(void);
static float ds_lq_camera_zoom_value(void);
static void ds_lq_camera_zoom_set(bool enabled, float value);
static void ds_lq_auto_smite_set(bool enabled);
static void ds_lq_auto_smite_objectives_only_set(bool enabled);
static bool ds_lq_show_enemies_enabled(void);
static void ds_lq_show_enemies_set(bool enabled);
static bool ds_lq_show_summoner_enabled(void);
static void ds_lq_show_summoner_set(bool enabled);
static bool ds_lq_has_render_source(void);
static void ds_lq_invalidate_projection_for_orientation(void);
static void ds_hosted_apply_lq(void);

static NSString * const kDSHostedCamZoomEnabledKey = @"lq_camxa_enabled";
static NSString * const kDSHostedShowEnemiesEnabledKey = @"lq_show_enemies_enabled";
static NSString * const kDSHostedShowSummonerEnabledKey = @"lq_show_summoner_enabled";
static NSString * const kDSHostedCamZoomValueKey = @"lq_camxa_value";
static NSString * const kDSHostedAutoSmiteEnabledKey = @"lq_auto_smite_enabled";
static NSString * const kDSHostedAutoSmiteObjectivesOnlyKey =
    @"lq_auto_smite_objectives_only";
static NSString * const kDSHostedMenuAnchorXKey = @"lq_menu_anchor_x";
static NSString * const kDSHostedMenuAnchorYKey = @"lq_menu_anchor_y";
static NSString * const kDSHostedMenuPanelXKey = @"lq_menu_panel_x";
static NSString * const kDSHostedMenuPanelYKey = @"lq_menu_panel_y";
static NSString * const kDSHostedMinimapOffsetXKey = @"lq_minimap_offset_x";
static NSString * const kDSHostedMinimapOffsetYKey = @"lq_minimap_offset_y";
static inline UIColor *ds_hosted_menu_accent(void) {
    return [UIColor colorWithWhite:0.88 alpha:1.0];
}

static UILabel *ds_hosted_section_label(NSString *text) {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text;
    label.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    label.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightSemibold];
    return label;
}

static UIView *ds_hosted_separator(void) {
    UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
    view.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    return view;
}

static const double kDSHostedMenuLevel = 10000020.0;
static const float kDSHostedCamZoomMin = 1.0f;
static const float kDSHostedCamZoomMax = 10.0f;
static const float kDSHostedMinimapOffsetMin = -200.0f;
static const float kDSHostedMinimapOffsetMax = 200.0f;
static const CGFloat kDSHostedMenuButtonSize = 18.0;
static const CGFloat kDSHostedMenuSymbolSize = 8.0;
enum : NSInteger {
    kDSHostedMinimapXMinusTag = 1,
    kDSHostedMinimapXPlusTag,
    kDSHostedMinimapYMinusTag,
    kDSHostedMinimapYPlusTag,
};
static std::atomic<float> g_hostedMinimapOffsetX(0.0f);
static std::atomic<float> g_hostedMinimapOffsetY(0.0f);

static void ds_hosted_minimap_load_offsets(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        float x = (float)[defaults doubleForKey:kDSHostedMinimapOffsetXKey];
        float y = (float)[defaults doubleForKey:kDSHostedMinimapOffsetYKey];
        if (!isfinite(x)) x = 0.0f;
        if (!isfinite(y)) y = 0.0f;
        g_hostedMinimapOffsetX.store(
            fminf(fmaxf(x, kDSHostedMinimapOffsetMin),
                  kDSHostedMinimapOffsetMax),
            std::memory_order_release);
        g_hostedMinimapOffsetY.store(
            fminf(fmaxf(y, kDSHostedMinimapOffsetMin),
                  kDSHostedMinimapOffsetMax),
            std::memory_order_release);
    });
}

static CGPoint ds_hosted_minimap_offset(void) {
    ds_hosted_minimap_load_offsets();
    return CGPointMake(
        g_hostedMinimapOffsetX.load(std::memory_order_acquire),
        g_hostedMinimapOffsetY.load(std::memory_order_acquire));
}

static void ds_hosted_minimap_set_offset(CGPoint offset) {
    ds_hosted_minimap_load_offsets();
    float x = isfinite(offset.x) ? (float)offset.x : 0.0f;
    float y = isfinite(offset.y) ? (float)offset.y : 0.0f;
    x = fminf(fmaxf(x, kDSHostedMinimapOffsetMin),
              kDSHostedMinimapOffsetMax);
    y = fminf(fmaxf(y, kDSHostedMinimapOffsetMin),
              kDSHostedMinimapOffsetMax);
    g_hostedMinimapOffsetX.store(x, std::memory_order_release);
    g_hostedMinimapOffsetY.store(y, std::memory_order_release);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setDouble:x forKey:kDSHostedMinimapOffsetXKey];
    [defaults setDouble:y forKey:kDSHostedMinimapOffsetYKey];
}

static UIImage *ds_hosted_menu_toggle_image(void) {
    static UIImage *image = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UIImage *symbol = [UIImage systemImageNamed:@"slider.horizontal.3"];
        if (symbol) {
            image = [symbol imageByApplyingSymbolConfiguration:
                [UIImageSymbolConfiguration
                    configurationWithPointSize:kDSHostedMenuSymbolSize
                                         weight:UIImageSymbolWeightSemibold]];
        }
    });
    return image;
}

static UIButton *ds_hosted_minimap_step_button(NSString *symbolName,
                                                NSInteger tag,
                                                NSString *accessibilityLabel) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = tag;
    button.tintColor = UIColor.whiteColor;
    button.accessibilityLabel = accessibilityLabel;
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    button.layer.cornerRadius = 9.0;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    button.layer.borderWidth = 0.5;
    UIImage *image = [UIImage systemImageNamed:symbolName];
    if (image) {
        image = [image imageByApplyingSymbolConfiguration:
            [UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                             weight:UIImageSymbolWeightSemibold]];
        [button setImage:image forState:UIControlStateNormal];
    } else {
        [button setTitle:[symbolName isEqualToString:@"plus"] ? @"+" : @"-"
                forState:UIControlStateNormal];
        [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    }
    return button;
}

@class DSESPMenuViewController;

// Interactive sibling of DSESPHostedWindow: touchable, still system/secure so
// SpringBoard can host it above the game.
@interface DSESPMenuWindow : UIWindow
@end

@implementation DSESPMenuWindow
+ (BOOL)_isSystemWindow { return YES; }
- (BOOL)_isWindowServerHostingManaged { return NO; }
- (BOOL)_ignoresHitTest { return NO; }
- (BOOL)_isSecure { return YES; }
- (BOOL)_shouldCreateContextAsSecure { return YES; }
- (BOOL)keepContextInBackground { return YES; }
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self || hit == self.rootViewController.view) return nil;
    SEL acceptSel = NSSelectorFromString(@"dsShouldAcceptHitView:");
    if ([self.rootViewController respondsToSelector:acceptSel]) {
        BOOL accepted = ((BOOL (*)(id, SEL, UIView *))objc_msgSend)(self.rootViewController,
                                                                    acceptSel, hit);
        if (!accepted) return nil;
    }
    return hit;
}
@end

static UIWindow *g_hostedMenuWindow = nil;
static DSESPMenuViewController *g_hostedMenuViewController = nil;
static uint64_t g_hostedMenuRemoteController = 0;
static unsigned g_hostedMenuContextId = 0;
static BOOL g_hostedMenuExpanded = NO;
static int g_hostedMenuLastOrientation = 0;
static CFAbsoluteTime g_hostedMenuLastSetupTryAt = 0;
static CFAbsoluteTime g_hostedMenuLastRegisterTryAt = 0;

static CGRect ds_hosted_menu_frame(void) {
    // Full screen; hit testing inside the view controller decides what is
    // touchable, everything else falls through to the game.
    return UIScreen.mainScreen.bounds;
}

static void ds_hosted_menu_set_expanded(BOOL expanded);

@interface DSESPMenuViewController : UIViewController
- (void)dsSetExpanded:(BOOL)expanded;
- (void)dsApplyOrientation;
- (BOOL)dsShouldAcceptHitView:(UIView *)hitView;
@end

@implementation DSESPMenuViewController {
    UIView *_contentView;
    UIView *_panelView;
    UIButton *_toggleButton;
    UIButton *_closeButton;
    UILabel *_titleLabel;
    UIView *_sidebarView;
    UIView *_sidebarSeparator;
    UIButton *_espTabButton;
    UIButton *_settingTabButton;
    UIView *_espPageView;
    UIView *_settingPageView;
    NSInteger _selectedTab;
    UILabel *_enableLabel;
    UISwitch *_enableSwitch;
    UILabel *_autoSmiteLabel;
    UISwitch *_autoSmiteSwitch;
    UILabel *_autoSmiteObjectivesOnlyLabel;
    UISwitch *_autoSmiteObjectivesOnlySwitch;
    UILabel *_showEnemiesLabel;
    UISwitch *_showEnemiesSwitch;
    UILabel *_showSummonerLabel;
    UISwitch *_showSummonerSwitch;
    UIView *_headerSeparator;
    UIView *_espRowSep1;
    UIView *_espRowSep2;
    UIView *_espRowSep3;
    UIView *_settingRowSep1;
    UIView *_settingRowSep2;
    UIView *_settingRowSep3;
    UILabel *_zoomLabel;
    UISlider *_zoomSlider;
    UILabel *_zoomValueLabel;
    UILabel *_minimapXLabel;
    UIButton *_minimapXMinusButton;
    UISlider *_minimapXSlider;
    UIButton *_minimapXPlusButton;
    UILabel *_minimapXValueLabel;
    UILabel *_minimapYLabel;
    UIButton *_minimapYMinusButton;
    UISlider *_minimapYSlider;
    UIButton *_minimapYPlusButton;
    UILabel *_minimapYValueLabel;
    UIButton *_resetButton;
    CGPoint _buttonAnchorUnit;
    CGPoint _panelAnchorUnit;
    CGPoint _dragStartAnchor;
    BOOL _hasButtonAnchor;
    BOOL _hasPanelAnchor;
    BOOL _hasAppliedOrientation;
    int _appliedOrientation;
    CGRect _appliedWindowBounds;
}

- (void)loadView {
    self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.view.opaque = NO;
    self.view.backgroundColor = UIColor.clearColor;

    _contentView = [[UIView alloc] initWithFrame:self.view.bounds];
    _contentView.opaque = NO;
    _contentView.backgroundColor = UIColor.clearColor;
    [self.view addSubview:_contentView];

    _panelView = [[UIView alloc] initWithFrame:CGRectZero];
    _panelView.backgroundColor = [UIColor colorWithRed:0.05 green:0.05
                                                  blue:0.06 alpha:0.94];
    _panelView.layer.cornerRadius = 10.0;
    _panelView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    _panelView.layer.borderWidth = 0.75;
    _panelView.layer.shadowColor = UIColor.blackColor.CGColor;
    _panelView.layer.shadowOpacity = 0.35;
    _panelView.layer.shadowRadius = 10.0;
    _panelView.layer.shadowOffset = CGSizeMake(0.0, 4.0);
    [_contentView addSubview:_panelView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = @"DARKLQ";
    _titleLabel.textColor = [UIColor colorWithWhite:0.95 alpha:1.0];
    _titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    _titleLabel.userInteractionEnabled = YES;
    UIPanGestureRecognizer *titlePan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(dsMenuPanelPanned:)];
    [_titleLabel addGestureRecognizer:titlePan];
    [_panelView addSubview:_titleLabel];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _closeButton.tintColor = [UIColor colorWithWhite:0.75 alpha:1.0];
    UIImage *closeImage = [UIImage systemImageNamed:@"xmark"];
    if (closeImage) {
        closeImage = [closeImage imageByApplyingSymbolConfiguration:
            [UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                             weight:UIImageSymbolWeightSemibold]];
        [_closeButton setImage:closeImage forState:UIControlStateNormal];
    } else {
        [_closeButton setTitle:@"X" forState:UIControlStateNormal];
        [_closeButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    }
    [_closeButton addTarget:self action:@selector(dsCloseTapped:)
           forControlEvents:UIControlEventTouchUpInside];
    [_panelView addSubview:_closeButton];

    _headerSeparator = ds_hosted_separator();
    [_panelView addSubview:_headerSeparator];

    _sidebarView = [[UIView alloc] initWithFrame:CGRectZero];
    _sidebarView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.02];
    [_panelView addSubview:_sidebarView];

    _sidebarSeparator = ds_hosted_separator();
    [_panelView addSubview:_sidebarSeparator];

    auto makeTabBtn = ^UIButton *(NSString *title, NSString *symbolName, NSInteger tag) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = tag;
        btn.layer.cornerRadius = 7.0;
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.contentEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 8);
        btn.titleEdgeInsets = UIEdgeInsetsMake(0, 6, 0, 0);
        btn.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
        [btn setTitle:title forState:UIControlStateNormal];
        UIImage *sym = [UIImage systemImageNamed:symbolName];
        if (sym) {
            sym = [sym imageByApplyingSymbolConfiguration:
                [UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                 weight:UIImageSymbolWeightMedium]];
            [btn setImage:sym forState:UIControlStateNormal];
        }
        return btn;
    };

    _espTabButton = makeTabBtn(@"ESP", @"eye", 0);
    [_espTabButton addTarget:self action:@selector(dsTabTapped:)
            forControlEvents:UIControlEventTouchUpInside];
    [_sidebarView addSubview:_espTabButton];

    _settingTabButton = makeTabBtn(@"Setting", @"gearshape", 1);
    [_settingTabButton addTarget:self action:@selector(dsTabTapped:)
                forControlEvents:UIControlEventTouchUpInside];
    [_sidebarView addSubview:_settingTabButton];

    _espPageView = [[UIView alloc] initWithFrame:CGRectZero];
    _espPageView.backgroundColor = UIColor.clearColor;
    [_panelView addSubview:_espPageView];

    _settingPageView = [[UIView alloc] initWithFrame:CGRectZero];
    _settingPageView.backgroundColor = UIColor.clearColor;
    [_panelView addSubview:_settingPageView];

    _espRowSep1 = ds_hosted_separator();
    [_espPageView addSubview:_espRowSep1];
    _espRowSep2 = ds_hosted_separator();
    [_espPageView addSubview:_espRowSep2];
    _espRowSep3 = ds_hosted_separator();
    [_espPageView addSubview:_espRowSep3];

    _settingRowSep1 = ds_hosted_separator();
    [_settingPageView addSubview:_settingRowSep1];
    _settingRowSep2 = ds_hosted_separator();
    [_settingPageView addSubview:_settingRowSep2];
    _settingRowSep3 = ds_hosted_separator();
    [_settingPageView addSubview:_settingRowSep3];

    _enableLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _enableLabel.text = @"Cam Xa";
    _enableLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _enableLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_settingPageView addSubview:_enableLabel];

    _enableSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _enableSwitch.onTintColor = [UIColor colorWithWhite:0.42 alpha:1.0];
    _enableSwitch.thumbTintColor = UIColor.whiteColor;
    _enableSwitch.transform = CGAffineTransformMakeScale(0.78, 0.78);
    [_enableSwitch addTarget:self action:@selector(dsEnableSwitchChanged:)
            forControlEvents:UIControlEventValueChanged];
    [_settingPageView addSubview:_enableSwitch];

    _autoSmiteLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _autoSmiteLabel.text = @"Auto Trừng Trị";
    _autoSmiteLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _autoSmiteLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_espPageView addSubview:_autoSmiteLabel];

    _autoSmiteSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _autoSmiteSwitch.onTintColor = [UIColor colorWithWhite:0.42 alpha:1.0];
    _autoSmiteSwitch.thumbTintColor = UIColor.whiteColor;
    _autoSmiteSwitch.transform = CGAffineTransformMakeScale(0.78, 0.78);
    [_autoSmiteSwitch addTarget:self action:@selector(dsAutoSmiteSwitchChanged:)
                 forControlEvents:UIControlEventValueChanged];
    [_espPageView addSubview:_autoSmiteSwitch];

    _autoSmiteObjectivesOnlyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _autoSmiteObjectivesOnlyLabel.text = @"Chỉ Rồng / Tà";
    _autoSmiteObjectivesOnlyLabel.textColor =
        [UIColor colorWithWhite:0.90 alpha:1.0];
    _autoSmiteObjectivesOnlyLabel.font =
        [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_espPageView addSubview:_autoSmiteObjectivesOnlyLabel];

    _autoSmiteObjectivesOnlySwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _autoSmiteObjectivesOnlySwitch.onTintColor = [UIColor colorWithWhite:0.42 alpha:1.0];
    _autoSmiteObjectivesOnlySwitch.thumbTintColor = UIColor.whiteColor;
    _autoSmiteObjectivesOnlySwitch.transform = CGAffineTransformMakeScale(0.78, 0.78);
    [_autoSmiteObjectivesOnlySwitch
        addTarget:self
           action:@selector(dsAutoSmiteObjectivesOnlySwitchChanged:)
 forControlEvents:UIControlEventValueChanged];
    [_espPageView addSubview:_autoSmiteObjectivesOnlySwitch];

    _showEnemiesLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _showEnemiesLabel.text = @"Hiện Địch";
    _showEnemiesLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _showEnemiesLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_espPageView addSubview:_showEnemiesLabel];

    _showEnemiesSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _showEnemiesSwitch.onTintColor = [UIColor colorWithWhite:0.42 alpha:1.0];
    _showEnemiesSwitch.thumbTintColor = UIColor.whiteColor;
    _showEnemiesSwitch.transform = CGAffineTransformMakeScale(0.78, 0.78);
    [_showEnemiesSwitch addTarget:self
                           action:@selector(dsShowEnemiesSwitchChanged:)
                 forControlEvents:UIControlEventValueChanged];
    [_espPageView addSubview:_showEnemiesSwitch];

    _showSummonerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _showSummonerLabel.text = @"Hiện Phụ Trợ";
    _showSummonerLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _showSummonerLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_espPageView addSubview:_showSummonerLabel];

    _showSummonerSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _showSummonerSwitch.onTintColor = [UIColor colorWithWhite:0.42 alpha:1.0];
    _showSummonerSwitch.thumbTintColor = UIColor.whiteColor;
    _showSummonerSwitch.transform = CGAffineTransformMakeScale(0.78, 0.78);
    [_showSummonerSwitch addTarget:self
                            action:@selector(dsShowSummonerSwitchChanged:)
                  forControlEvents:UIControlEventValueChanged];
    [_espPageView addSubview:_showSummonerSwitch];

    _zoomLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _zoomLabel.text = @"Zoom";
    _zoomLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _zoomLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_settingPageView addSubview:_zoomLabel];

    _zoomSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    _zoomSlider.minimumValue = kDSHostedCamZoomMin;
    _zoomSlider.maximumValue = kDSHostedCamZoomMax;
    _zoomSlider.continuous = YES;
    _zoomSlider.thumbTintColor = UIColor.whiteColor;
    _zoomSlider.minimumTrackTintColor = [UIColor colorWithWhite:0.78 alpha:1.0];
    _zoomSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [_zoomSlider addTarget:self action:@selector(dsZoomSliderChanged:)
          forControlEvents:UIControlEventValueChanged];
    [_settingPageView addSubview:_zoomSlider];

    _zoomValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _zoomValueLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
    _zoomValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5 weight:UIFontWeightMedium];
    _zoomValueLabel.textAlignment = NSTextAlignmentRight;
    [_settingPageView addSubview:_zoomValueLabel];

    _minimapXLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _minimapXLabel.text = @"Map X";
    _minimapXLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _minimapXLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_settingPageView addSubview:_minimapXLabel];

    _minimapXMinusButton = ds_hosted_minimap_step_button(
        @"minus", kDSHostedMinimapXMinusTag, @"Decrease minimap X");
    [_minimapXMinusButton addTarget:self
                             action:@selector(dsMinimapStepTapped:)
                   forControlEvents:UIControlEventTouchUpInside];
    [_settingPageView addSubview:_minimapXMinusButton];

    _minimapXSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    _minimapXSlider.minimumValue = kDSHostedMinimapOffsetMin;
    _minimapXSlider.maximumValue = kDSHostedMinimapOffsetMax;
    _minimapXSlider.continuous = YES;
    _minimapXSlider.thumbTintColor = UIColor.whiteColor;
    _minimapXSlider.minimumTrackTintColor = [UIColor colorWithWhite:0.78 alpha:1.0];
    _minimapXSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [_minimapXSlider addTarget:self action:@selector(dsMinimapOffsetChanged:)
               forControlEvents:UIControlEventValueChanged];
    [_settingPageView addSubview:_minimapXSlider];

    _minimapXPlusButton = ds_hosted_minimap_step_button(
        @"plus", kDSHostedMinimapXPlusTag, @"Increase minimap X");
    [_minimapXPlusButton addTarget:self
                            action:@selector(dsMinimapStepTapped:)
                  forControlEvents:UIControlEventTouchUpInside];
    [_settingPageView addSubview:_minimapXPlusButton];

    _minimapXValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _minimapXValueLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
    _minimapXValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5 weight:UIFontWeightMedium];
    _minimapXValueLabel.textAlignment = NSTextAlignmentRight;
    [_settingPageView addSubview:_minimapXValueLabel];

    _minimapYLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _minimapYLabel.text = @"Map Y";
    _minimapYLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    _minimapYLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    [_settingPageView addSubview:_minimapYLabel];

    _minimapYMinusButton = ds_hosted_minimap_step_button(
        @"minus", kDSHostedMinimapYMinusTag, @"Decrease minimap Y");
    [_minimapYMinusButton addTarget:self
                             action:@selector(dsMinimapStepTapped:)
                   forControlEvents:UIControlEventTouchUpInside];
    [_settingPageView addSubview:_minimapYMinusButton];

    _minimapYSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    _minimapYSlider.minimumValue = kDSHostedMinimapOffsetMin;
    _minimapYSlider.maximumValue = kDSHostedMinimapOffsetMax;
    _minimapYSlider.continuous = YES;
    _minimapYSlider.thumbTintColor = UIColor.whiteColor;
    _minimapYSlider.minimumTrackTintColor = [UIColor colorWithWhite:0.78 alpha:1.0];
    _minimapYSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [_minimapYSlider addTarget:self action:@selector(dsMinimapOffsetChanged:)
               forControlEvents:UIControlEventValueChanged];
    [_settingPageView addSubview:_minimapYSlider];

    _minimapYPlusButton = ds_hosted_minimap_step_button(
        @"plus", kDSHostedMinimapYPlusTag, @"Increase minimap Y");
    [_minimapYPlusButton addTarget:self
                            action:@selector(dsMinimapStepTapped:)
                  forControlEvents:UIControlEventTouchUpInside];
    [_settingPageView addSubview:_minimapYPlusButton];

    _minimapYValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _minimapYValueLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
    _minimapYValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5 weight:UIFontWeightMedium];
    _minimapYValueLabel.textAlignment = NSTextAlignmentRight;
    [_settingPageView addSubview:_minimapYValueLabel];

    _resetButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_resetButton setTitle:@"Reset mặc định" forState:UIControlStateNormal];
    [_resetButton setTitleColor:[UIColor colorWithWhite:0.85 alpha:1.0] forState:UIControlStateNormal];
    _resetButton.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    _resetButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    _resetButton.layer.cornerRadius = 7.0;
    _resetButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
    _resetButton.layer.borderWidth = 0.75;
    [_resetButton addTarget:self action:@selector(dsResetTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_settingPageView addSubview:_resetButton];

    _selectedTab = 0;
    [self dsApplyTabSelection];

    _toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _toggleButton.backgroundColor = [UIColor colorWithRed:0.05 green:0.05
                                                    blue:0.06 alpha:0.92];
    _toggleButton.tintColor = UIColor.whiteColor;
    _toggleButton.layer.cornerRadius = kDSHostedMenuButtonSize * 0.5;
    _toggleButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
    _toggleButton.layer.borderWidth = 1.0;
    _toggleButton.layer.shadowColor = UIColor.blackColor.CGColor;
    _toggleButton.layer.shadowOpacity = 0.5;
    _toggleButton.layer.shadowRadius = 8.0;
    _toggleButton.layer.shadowOffset = CGSizeMake(0.0, 3.0);
    UIImage *image = ds_hosted_menu_toggle_image();
    if (image) {
        [_toggleButton setImage:image forState:UIControlStateNormal];
    } else {
        [_toggleButton setTitle:@"LQ" forState:UIControlStateNormal];
        [_toggleButton setTitleColor:ds_hosted_menu_accent() forState:UIControlStateNormal];
        _toggleButton.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
    }
    [_toggleButton addTarget:self action:@selector(dsToggleTapped:) forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *menuPan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(dsMenuButtonPanned:)];
    [_toggleButton addGestureRecognizer:menuPan];
    [_contentView addSubview:_toggleButton];

    // Seed controls from persisted state so the first render uses the saved
    // camera zoom and minimap correction.
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:@"lq_camxa_straight"];
    _enableSwitch.on = [defaults boolForKey:kDSHostedCamZoomEnabledKey];
    _autoSmiteSwitch.on = [defaults boolForKey:kDSHostedAutoSmiteEnabledKey];
    _autoSmiteObjectivesOnlySwitch.on =
        [defaults boolForKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    // Existing installs pre-date this switch: keep enemy ESP on by default.
    if (![defaults objectForKey:kDSHostedShowEnemiesEnabledKey]) {
        [defaults setBool:YES forKey:kDSHostedShowEnemiesEnabledKey];
    }
    _showEnemiesSwitch.on = [defaults boolForKey:kDSHostedShowEnemiesEnabledKey];
    if (![defaults objectForKey:kDSHostedShowSummonerEnabledKey]) {
        [defaults setBool:YES forKey:kDSHostedShowSummonerEnabledKey];
    }
    _showSummonerSwitch.on = [defaults boolForKey:kDSHostedShowSummonerEnabledKey];
    id storedZoom = [defaults objectForKey:kDSHostedCamZoomValueKey];
    id storedAnchorX = [defaults objectForKey:kDSHostedMenuAnchorXKey];
    id storedAnchorY = [defaults objectForKey:kDSHostedMenuAnchorYKey];
    if (storedAnchorX && storedAnchorY) {
        CGFloat x = (CGFloat)[storedAnchorX doubleValue];
        CGFloat y = (CGFloat)[storedAnchorY doubleValue];
        if (isfinite(x) && isfinite(y) && x >= 0.0 && x <= 1.0 &&
            y >= 0.0 && y <= 1.0) {
            _buttonAnchorUnit = CGPointMake(x, y);
            _hasButtonAnchor = YES;
        }
    }
    id storedPanelX = [defaults objectForKey:kDSHostedMenuPanelXKey];
    id storedPanelY = [defaults objectForKey:kDSHostedMenuPanelYKey];
    if (storedPanelX && storedPanelY) {
        CGFloat x = (CGFloat)[storedPanelX doubleValue];
        CGFloat y = (CGFloat)[storedPanelY doubleValue];
        if (isfinite(x) && isfinite(y) && x >= 0.0 && x <= 1.0 &&
            y >= 0.0 && y <= 1.0) {
            _panelAnchorUnit = CGPointMake(x, y);
            _hasPanelAnchor = YES;
        }
    }
    float initialZoom = storedZoom ? (float)[storedZoom doubleValue] : 1.0f;
    if (!isfinite(initialZoom)) initialZoom = 1.0f;
    _zoomSlider.value = fminf(fmaxf(initialZoom, kDSHostedCamZoomMin),
                              kDSHostedCamZoomMax);
    ds_lq_camera_zoom_set(_enableSwitch.on, _zoomSlider.value);
    ds_lq_auto_smite_set(_autoSmiteSwitch.on);
    ds_lq_auto_smite_objectives_only_set(
        _autoSmiteObjectivesOnlySwitch.on);
    CGPoint minimapOffset = ds_hosted_minimap_offset();
    _minimapXSlider.value = (float)minimapOffset.x;
    _minimapYSlider.value = (float)minimapOffset.y;

    [self dsSetExpanded:g_hostedMenuExpanded];
    [self dsUpdateValueLabel];
    [self dsApplyOrientation];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self dsApplyOrientation];
}

- (BOOL)prefersStatusBarHidden { return YES; }

- (void)dsSetExpanded:(BOOL)expanded {
    BOOL desiredPanelHidden = !expanded;
    BOOL changed = g_hostedMenuExpanded != expanded ||
                   _panelView.hidden != desiredPanelHidden;
    g_hostedMenuExpanded = expanded;
    if (!changed) return;
    _panelView.hidden = desiredPanelHidden;
    [self dsLayoutMenu];
}

- (void)dsApplyTabSelection {
    BOOL espActive = (_selectedTab == 0);
    _espPageView.hidden = !espActive;
    _settingPageView.hidden = espActive;
    _espTabButton.backgroundColor = espActive
        ? [UIColor colorWithWhite:1.0 alpha:0.12] : UIColor.clearColor;
    _settingTabButton.backgroundColor = !espActive
        ? [UIColor colorWithWhite:1.0 alpha:0.12] : UIColor.clearColor;
    UIColor *activeTint = [UIColor colorWithWhite:0.96 alpha:1.0];
    UIColor *idleTint = [UIColor colorWithWhite:0.52 alpha:1.0];
    _espTabButton.tintColor = espActive ? activeTint : idleTint;
    [_espTabButton setTitleColor:(espActive ? activeTint : idleTint)
                        forState:UIControlStateNormal];
    _settingTabButton.tintColor = !espActive ? activeTint : idleTint;
    [_settingTabButton setTitleColor:(!espActive ? activeTint : idleTint)
                            forState:UIControlStateNormal];
}

- (void)dsTabTapped:(UIButton *)sender {
    _selectedTab = sender.tag;
    [self dsApplyTabSelection];
}

- (void)dsLayoutMenu {
    CGRect bounds = _contentView.bounds;
    CGFloat boundsW = CGRectGetWidth(bounds);
    CGFloat boundsH = CGRectGetHeight(bounds);
    CGFloat panelW = MIN((CGFloat)430.0, MAX((CGFloat)330.0, boundsW - 40.0));
    CGFloat panelH = MIN((CGFloat)252.0, MAX((CGFloat)216.0, boundsH - 36.0));
    CGFloat defaultPanelY = MAX((CGFloat)16.0, (boundsH - panelH) * 0.5);
    CGPoint buttonAnchor = _hasButtonAnchor
        ? CGPointMake(_buttonAnchorUnit.x * boundsW,
                      _buttonAnchorUnit.y * boundsH)
        : CGPointMake(14.0 + kDSHostedMenuButtonSize * 0.5,
                      defaultPanelY + 24.0 + kDSHostedMenuButtonSize * 0.5);
    CGFloat buttonHalf = kDSHostedMenuButtonSize * 0.5;
    buttonAnchor.x = MIN(MAX(buttonAnchor.x, buttonHalf + 4.0),
                         boundsW - buttonHalf - 4.0);
    buttonAnchor.y = MIN(MAX(buttonAnchor.y, buttonHalf + 4.0),
                         boundsH - buttonHalf - 4.0);
    _buttonAnchorUnit = CGPointMake(buttonAnchor.x / MAX(boundsW, 1.0),
                                    buttonAnchor.y / MAX(boundsH, 1.0));
    _toggleButton.bounds = CGRectMake(0, 0, kDSHostedMenuButtonSize,
                                       kDSHostedMenuButtonSize);
    _toggleButton.center = buttonAnchor;
    if (!g_hostedMenuExpanded) {
        _panelView.frame = CGRectZero;
        return;
    }

    CGPoint panelAnchor = _hasPanelAnchor
        ? CGPointMake(_panelAnchorUnit.x * boundsW, _panelAnchorUnit.y * boundsH)
        : CGPointMake(boundsW * 0.5, defaultPanelY + panelH * 0.5);
    panelAnchor.x = MIN(MAX(panelAnchor.x, panelW * 0.5 + 10.0),
                        boundsW - panelW * 0.5 - 10.0);
    panelAnchor.y = MIN(MAX(panelAnchor.y, panelH * 0.5 + 10.0),
                        boundsH - panelH * 0.5 - 10.0);
    _panelAnchorUnit = CGPointMake(panelAnchor.x / MAX(boundsW, 1.0),
                                   panelAnchor.y / MAX(boundsH, 1.0));
    CGFloat panelX = panelAnchor.x - panelW * 0.5;
    CGFloat panelY = panelAnchor.y - panelH * 0.5;
    _panelView.frame = CGRectMake(panelX, panelY, panelW, panelH);

    // Header
    CGFloat headerH = 36.0;
    _titleLabel.frame = CGRectMake(14.0, 0.0, panelW - 52.0, headerH);
    _closeButton.frame = CGRectMake(panelW - 38.0, 2.0, 32.0, 32.0);
    _headerSeparator.frame = CGRectMake(0.0, headerH, panelW, 0.5);

    // Left sidebar (ESP / Setting)
    CGFloat sidebarW = 98.0;
    CGFloat bodyY = headerH + 0.5;
    CGFloat bodyH = panelH - bodyY;
    _sidebarView.frame = CGRectMake(0.0, bodyY, sidebarW, bodyH);
    _sidebarSeparator.frame = CGRectMake(sidebarW, bodyY, 0.5, bodyH);
    _espTabButton.frame = CGRectMake(8.0, 10.0, sidebarW - 16.0, 32.0);
    _settingTabButton.frame = CGRectMake(8.0, 48.0, sidebarW - 16.0, 32.0);

    // Right page container
    CGFloat pageX = sidebarW + 0.5;
    CGFloat pageW = panelW - pageX;
    _espPageView.frame = CGRectMake(pageX, bodyY, pageW, bodyH);
    _settingPageView.frame = CGRectMake(pageX, bodyY, pageW, bodyH);

    // ESP tab rows
    CGFloat espRowH = 44.0;
    CGFloat padX = 14.0;
    _showEnemiesLabel.frame = CGRectMake(padX, 0.0, pageW - 80.0, espRowH);
    _showEnemiesSwitch.frame = CGRectMake(pageW - 62.0, (espRowH - 31.0) * 0.5, 51.0, 31.0);
    _espRowSep1.frame = CGRectMake(padX, espRowH, pageW - padX * 2.0, 0.5);

    _showSummonerLabel.frame = CGRectMake(padX, espRowH, pageW - 80.0, espRowH);
    _showSummonerSwitch.frame = CGRectMake(pageW - 62.0, espRowH + (espRowH - 31.0) * 0.5, 51.0, 31.0);
    _espRowSep2.frame = CGRectMake(padX, espRowH * 2.0, pageW - padX * 2.0, 0.5);

    _autoSmiteLabel.frame = CGRectMake(padX, espRowH * 2.0, pageW - 80.0, espRowH);
    _autoSmiteSwitch.frame = CGRectMake(pageW - 62.0, espRowH * 2.0 + (espRowH - 31.0) * 0.5, 51.0, 31.0);
    _espRowSep3.frame = CGRectMake(padX, espRowH * 3.0, pageW - padX * 2.0, 0.5);

    _autoSmiteObjectivesOnlyLabel.frame = CGRectMake(padX, espRowH * 3.0, pageW - 80.0, espRowH);
    _autoSmiteObjectivesOnlySwitch.frame = CGRectMake(pageW - 62.0, espRowH * 3.0 + (espRowH - 31.0) * 0.5, 51.0, 31.0);

    // Setting tab rows
    CGFloat sRowH = 38.0;
    _enableLabel.frame = CGRectMake(padX, 0.0, pageW - 80.0, sRowH);
    _enableSwitch.frame = CGRectMake(pageW - 62.0, (sRowH - 31.0) * 0.5, 51.0, 31.0);
    _settingRowSep1.frame = CGRectMake(padX, sRowH, pageW - padX * 2.0, 0.5);

    _zoomLabel.frame = CGRectMake(padX, sRowH, 46.0, sRowH);
    _zoomValueLabel.frame = CGRectMake(pageW - 58.0, sRowH, 44.0, sRowH);
    _zoomSlider.frame = CGRectMake(62.0, sRowH + (sRowH - 24.0) * 0.5, pageW - 124.0, 24.0);
    _settingRowSep2.frame = CGRectMake(padX, sRowH * 2.0, pageW - padX * 2.0, 0.5);

    _minimapXLabel.frame = CGRectMake(padX, sRowH * 2.0, 42.0, sRowH);
    _minimapXMinusButton.frame = CGRectMake(58.0, sRowH * 2.0 + (sRowH - 24.0) * 0.5, 24.0, 24.0);
    _minimapXSlider.frame = CGRectMake(86.0, sRowH * 2.0 + (sRowH - 24.0) * 0.5, pageW - 158.0, 24.0);
    _minimapXPlusButton.frame = CGRectMake(pageW - 68.0, sRowH * 2.0 + (sRowH - 24.0) * 0.5, 24.0, 24.0);
    _minimapXValueLabel.frame = CGRectMake(pageW - 42.0, sRowH * 2.0, 28.0, sRowH);
    _settingRowSep3.frame = CGRectMake(padX, sRowH * 3.0, pageW - padX * 2.0, 0.5);

    _minimapYLabel.frame = CGRectMake(padX, sRowH * 3.0, 42.0, sRowH);
    _minimapYMinusButton.frame = CGRectMake(58.0, sRowH * 3.0 + (sRowH - 24.0) * 0.5, 24.0, 24.0);
    _minimapYSlider.frame = CGRectMake(86.0, sRowH * 3.0 + (sRowH - 24.0) * 0.5, pageW - 158.0, 24.0);
    _minimapYPlusButton.frame = CGRectMake(pageW - 68.0, sRowH * 3.0 + (sRowH - 24.0) * 0.5, 24.0, 24.0);
    _minimapYValueLabel.frame = CGRectMake(pageW - 42.0, sRowH * 3.0, 28.0, sRowH);

    _resetButton.frame = CGRectMake(padX, bodyH - 36.0, pageW - padX * 2.0, 28.0);
}

- (void)dsToggleTapped:(UIButton *)sender {
    (void)sender;
    ds_hosted_menu_set_expanded(!g_hostedMenuExpanded);
}

- (void)dsCloseTapped:(UIButton *)sender {
    (void)sender;
    ds_hosted_menu_set_expanded(NO);
}

- (void)dsMenuButtonPanned:(UIPanGestureRecognizer *)gesture {
    CGRect bounds = _contentView.bounds;
    CGFloat boundsW = CGRectGetWidth(bounds);
    CGFloat boundsH = CGRectGetHeight(bounds);
    if (boundsW <= 0.0 || boundsH <= 0.0) return;
    if (gesture.state == UIGestureRecognizerStateBegan) {
        _dragStartAnchor = CGPointMake(_buttonAnchorUnit.x * boundsW,
                                       _buttonAnchorUnit.y * boundsH);
    }
    CGPoint translation = [gesture translationInView:_contentView];
    CGPoint anchor = CGPointMake(_dragStartAnchor.x + translation.x,
                                 _dragStartAnchor.y + translation.y);
    CGFloat half = kDSHostedMenuButtonSize * 0.5;
    anchor.x = MIN(MAX(anchor.x, half + 4.0), boundsW - half - 4.0);
    anchor.y = MIN(MAX(anchor.y, half + 4.0), boundsH - half - 4.0);
    _buttonAnchorUnit = CGPointMake(anchor.x / boundsW, anchor.y / boundsH);
    _hasButtonAnchor = YES;
    [self dsLayoutMenu];
    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults setDouble:_buttonAnchorUnit.x forKey:kDSHostedMenuAnchorXKey];
        [defaults setDouble:_buttonAnchorUnit.y forKey:kDSHostedMenuAnchorYKey];
    }
}

- (void)dsMenuPanelPanned:(UIPanGestureRecognizer *)gesture {
    CGRect bounds = _contentView.bounds;
    CGFloat boundsW = CGRectGetWidth(bounds);
    CGFloat boundsH = CGRectGetHeight(bounds);
    if (boundsW <= 0.0 || boundsH <= 0.0) return;
    if (gesture.state == UIGestureRecognizerStateBegan) {
        _dragStartAnchor = CGPointMake(_panelAnchorUnit.x * boundsW,
                                       _panelAnchorUnit.y * boundsH);
    }
    CGPoint translation = [gesture translationInView:_contentView];
    CGFloat panelW = CGRectGetWidth(_panelView.bounds);
    CGFloat panelH = CGRectGetHeight(_panelView.bounds);
    CGPoint anchor = CGPointMake(_dragStartAnchor.x + translation.x,
                                 _dragStartAnchor.y + translation.y);
    anchor.x = MIN(MAX(anchor.x, panelW * 0.5 + 10.0),
                       boundsW - panelW * 0.5 - 10.0);
    anchor.y = MIN(MAX(anchor.y, panelH * 0.5 + 10.0),
                       boundsH - panelH * 0.5 - 10.0);
    _panelAnchorUnit = CGPointMake(anchor.x / boundsW, anchor.y / boundsH);
    _hasPanelAnchor = YES;
    [self dsLayoutMenu];
    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults setDouble:_panelAnchorUnit.x forKey:kDSHostedMenuPanelXKey];
        [defaults setDouble:_panelAnchorUnit.y forKey:kDSHostedMenuPanelYKey];
    }
}

- (void)dsApplyOrientation {
    if (!_contentView) return;
    CGRect windowBounds = self.view.bounds;
    int orientation = (int)ds_active_orientation();
    if (_hasAppliedOrientation && _appliedOrientation == orientation &&
        CGRectEqualToRect(_appliedWindowBounds, windowBounds)) return;
    _hasAppliedOrientation = YES;
    _appliedOrientation = orientation;
    _appliedWindowBounds = windowBounds;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _contentView.center = CGPointMake(CGRectGetWidth(windowBounds) * 0.5,
                                      CGRectGetHeight(windowBounds) * 0.5);
    if (UIInterfaceOrientationIsLandscape((UIInterfaceOrientation)orientation)) {
        _contentView.bounds = CGRectMake(0, 0, CGRectGetHeight(windowBounds),
                                         CGRectGetWidth(windowBounds));
        double angle = (orientation == UIInterfaceOrientationLandscapeLeft)
            ? -M_PI_2 : M_PI_2;
        _contentView.transform = CGAffineTransformMakeRotation(angle);
    } else {
        _contentView.bounds = windowBounds;
        _contentView.transform = CGAffineTransformIdentity;
    }
    [CATransaction commit];
    [self dsLayoutMenu];
}

- (BOOL)dsShouldAcceptHitView:(UIView *)hitView {
    if (!hitView || hitView == self.view || hitView == _contentView) return NO;
    for (UIView *view = hitView; view; view = view.superview) {
        if (view == _toggleButton) return YES;
        if (view == _panelView) return g_hostedMenuExpanded;
    }
    return NO;
}

- (void)dsEnableSwitchChanged:(UISwitch *)sender {
    ds_lq_camera_zoom_set(sender.on, _zoomSlider.value);
}

- (void)dsAutoSmiteSwitchChanged:(UISwitch *)sender {
    ds_lq_auto_smite_set(sender.on);
}

- (void)dsAutoSmiteObjectivesOnlySwitchChanged:(UISwitch *)sender {
    ds_lq_auto_smite_objectives_only_set(sender.on);
}

- (void)dsShowEnemiesSwitchChanged:(UISwitch *)sender {
    ds_lq_show_enemies_set(sender.on);
    // Repaint immediately with the current live source; waiting for the next
    // reader snapshot made the switch look unresponsive.
    if (NSThread.isMainThread) ds_hosted_apply_lq();
}

- (void)dsShowSummonerSwitchChanged:(UISwitch *)sender {
    ds_lq_show_summoner_set(sender.on);
    if (NSThread.isMainThread) ds_hosted_apply_lq();
}

- (void)dsZoomSliderChanged:(UISlider *)sender {
    // Moving the slider is an explicit request to use camera zoom. Keeping the
    // switch off here made every slider event restore the stock value.
    if (!_enableSwitch.on) {
        [_enableSwitch setOn:YES animated:YES];
    }
    ds_lq_camera_zoom_set(true, sender.value);
    [self dsUpdateValueLabel];
}

- (void)dsMinimapOffsetChanged:(UISlider *)sender {
    (void)sender;
    ds_hosted_minimap_set_offset(CGPointMake(_minimapXSlider.value,
                                             _minimapYSlider.value));
    [self dsUpdateValueLabel];
}

- (void)dsMinimapStepTapped:(UIButton *)sender {
    UISlider *slider = nil;
    float delta = 0.0f;
    switch (sender.tag) {
        case kDSHostedMinimapXMinusTag:
            slider = _minimapXSlider;
            delta = -1.0f;
            break;
        case kDSHostedMinimapXPlusTag:
            slider = _minimapXSlider;
            delta = 1.0f;
            break;
        case kDSHostedMinimapYMinusTag:
            slider = _minimapYSlider;
            delta = -1.0f;
            break;
        case kDSHostedMinimapYPlusTag:
            slider = _minimapYSlider;
            delta = 1.0f;
            break;
        default:
            return;
    }
    float value = fminf(fmaxf(slider.value + delta, slider.minimumValue),
                        slider.maximumValue);
    [slider setValue:value animated:NO];
    [self dsMinimapOffsetChanged:slider];
}

- (void)dsResetTapped:(UIButton *)sender {
    (void)sender;
    _enableSwitch.on = NO;
    _autoSmiteSwitch.on = NO;
    _autoSmiteObjectivesOnlySwitch.on = NO;
    _showEnemiesSwitch.on = YES;
    _showSummonerSwitch.on = YES;
    [_zoomSlider setValue:1.0f animated:YES];
    [_minimapXSlider setValue:0.0f animated:YES];
    [_minimapYSlider setValue:0.0f animated:YES];
    ds_lq_camera_zoom_set(false, 1.0f);
    ds_lq_auto_smite_set(false);
    ds_lq_auto_smite_objectives_only_set(false);
    ds_lq_show_enemies_set(true);
    ds_lq_show_summoner_set(true);
    ds_hosted_minimap_set_offset(CGPointZero);
    [self dsUpdateValueLabel];
}

- (void)dsUpdateValueLabel {
    _zoomValueLabel.text = [NSString stringWithFormat:@"%.2f", _zoomSlider.value];
    _minimapXValueLabel.text = [NSString stringWithFormat:@"%+.0f",
                               _minimapXSlider.value];
    _minimapYValueLabel.text = [NSString stringWithFormat:@"%+.0f",
                               _minimapYSlider.value];
}

@end

static void ds_hosted_menu_set_expanded(BOOL expanded) {
    g_hostedMenuExpanded = expanded;
    if (!g_hostedMenuWindow) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    CGRect windowFrame = ds_hosted_menu_frame();
    if (!CGRectEqualToRect(g_hostedMenuWindow.frame, windowFrame))
        g_hostedMenuWindow.frame = windowFrame;
    UIView *rootView = g_hostedMenuWindow.rootViewController.view;
    if (!CGRectEqualToRect(rootView.frame, g_hostedMenuWindow.bounds))
        rootView.frame = g_hostedMenuWindow.bounds;
    [g_hostedMenuViewController dsSetExpanded:expanded];
    [g_hostedMenuViewController dsApplyOrientation];
    [CATransaction commit];
}

static void ds_hosted_menu_register(unsigned contextId) {
    RemoteCall *process = g_springBoard;
    if (!process || !process.trojanMem || !contextId) return;
    if (g_hostedMenuRemoteController) return;
    uint64_t hostClass = ds_remote_class(process, "SBSAccessibilityWindowHostingController");
    if (!hostClass) return;
    uint64_t host = remote_msg(process, hostClass, ds_remote_sel(process, "alloc"), 0, 0, 0, 0);
    if (!host || !ds_remote_invoke_noarg_on_main(process, host, "init")) return;
    uint32_t cid = contextId;
    double level = kDSHostedMenuLevel;
    DSRemoteArgument args[2] = {
        { &cid, sizeof(cid) },
        { &level, sizeof(level) },
    };
    if (ds_remote_invoke_on_main(process, host,
                                 ds_remote_sel(process, "registerWindowWithContextID:atLevel:"),
                                 args, 2)) {
        g_hostedMenuRemoteController = host;
    }
}

// Main thread, all local UIKit. Returns the window's render-server context id.
static unsigned ds_hosted_menu_setup_on_main(void) {
    if (g_hostedMenuWindow) {
        g_hostedMenuWindow.hidden = NO;
        return g_hostedMenuContextId;
    }

    DSESPMenuWindow *window = [[DSESPMenuWindow alloc] initWithFrame:ds_hosted_menu_frame()];
    window.backgroundColor = UIColor.clearColor;
    window.windowLevel = kDSHostedMenuLevel;
    DSESPMenuViewController *rootVC = [[DSESPMenuViewController alloc] init];
    window.rootViewController = rootVC;
    window.hidden = NO;
    [window makeKeyAndVisible];

    unsigned contextId = ((unsigned (*)(id, SEL))objc_msgSend)(window, NSSelectorFromString(@"_contextId"));
    if (!contextId) {
        window.hidden = YES;
        return 0;
    }

    g_hostedMenuWindow = window;
    g_hostedMenuViewController = rootVC;
    g_hostedMenuContextId = contextId;
    ds_hosted_menu_set_expanded(g_hostedMenuExpanded);
    return contextId;
}

static void ds_hosted_menu_ensure(void) {
    if (g_hostedMenuWindow) {
        if (g_hostedMenuContextId && !g_hostedMenuRemoteController) {
            CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
            if (now - g_hostedMenuLastRegisterTryAt >= 2.0) {
                g_hostedMenuLastRegisterTryAt = now;
                ds_hosted_menu_register(g_hostedMenuContextId);
            }
        }
        return;
    }

    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - g_hostedMenuLastSetupTryAt < 2.0) return;
    g_hostedMenuLastSetupTryAt = now;
    dispatch_async(dispatch_get_main_queue(), ^{
        unsigned contextId = ds_hosted_menu_setup_on_main();
        if (contextId) {
            dispatch_async(ds_bridge_queue(), ^{
                ds_hosted_menu_register(contextId);
            });
        }
    });
}

#pragma mark - Mach-O main image identity

static BOOL ds_debug_macho_main_identity(uint64_t vmMap, uint64_t base) {
    struct mach_header_64 header = {};
    if (!ds_debug_read_bytes(vmMap, base, &header, sizeof(header)) ||
        header.magic != MH_MAGIC_64 || header.ncmds == 0 ||
        header.ncmds > 1024 || header.sizeofcmds == 0 ||
        header.sizeofcmds > (64U * 1024U)) {
        return NO;
    }

    std::vector<uint8_t> commands(header.sizeofcmds);
    if (!ds_debug_read_bytes(vmMap, base + sizeof(header),
                             commands.data(), commands.size())) {
        return NO;
    }

    size_t cursor = 0;
    for (uint32_t index = 0; index < header.ncmds; index++) {
        if (cursor + sizeof(struct load_command) > commands.size()) return NO;
        const struct load_command *command =
            (const struct load_command *)(commands.data() + cursor);
        if (command->cmdsize < sizeof(struct load_command) ||
            cursor + command->cmdsize > commands.size()) {
            return NO;
        }
        cursor += command->cmdsize;
    }
    return header.filetype == MH_EXECUTE;
}

static uint64_t ds_debug_find_main_image_base(uint64_t vmMap) {
    // Snapshot region starts under the lock; the identity probes below read
    // target memory and would deadlock on the (non-recursive) regions lock.
    std::vector<uint64_t> starts;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    for (const DSDebugVMRegion &region : g_debugVMRegions) {
        starts.push_back(region.start);
    }
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    for (uint64_t start : starts) {
        if (ds_debug_macho_main_identity(vmMap, start)) return start;
    }
    return 0;
}

#pragma mark - Hosted overlay window (registration performed inside SpringBoard)

// The window must be a real UIWindow with these overrides
// (sources/HUDMainWindow.mm — TrollSpeed's proven pattern).
@interface DSESPHostedWindow : UIWindow
@end

@implementation DSESPHostedWindow
+ (BOOL)_isSystemWindow { return YES; }
- (BOOL)_isWindowServerHostingManaged { return NO; }
- (BOOL)_ignoresHitTest { return YES; }
- (BOOL)_isSecure { return YES; }
- (BOOL)_shouldCreateContextAsSecure { return YES; }
// Keep the render-server context alive when our app backgrounds.
- (BOOL)keepContextInBackground { return YES; }
@end

@interface DSESPHostedViewController : UIViewController
@end

@implementation DSESPHostedViewController
- (void)loadView {
    self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.view.userInteractionEnabled = NO;
    self.view.opaque = NO;
    self.view.backgroundColor = UIColor.clearColor;
}
- (BOOL)prefersStatusBarHidden { return YES; }
@end

typedef struct {
    uint64_t generation;
    BOOL lqRenderSourceReady;
} DSHostedRenderSnapshot;

static os_unfair_lock g_hostedSnapshotLock = OS_UNFAIR_LOCK_INIT;
static DSHostedRenderSnapshot g_hostedSnapshots[2] = {};
static int g_hostedPublishedSnapshot = -1;
static uint64_t g_hostedSnapshotGeneration = 0;
static uint64_t g_hostedConsumedGeneration = 0;
static BOOL g_hostedFallbackApplyQueued = NO;
static uint64_t g_hostedFallbackToken = 0;
static std::atomic<double> g_hostedLastDisplayLinkTick(0.0);
static std::atomic<uint32_t> g_hostedMaximumFrameRate(60);
static std::atomic<uint64_t> g_hostedDisplayPulse(0);
// Accessed only by ds_bridge_queue. UINT64_MAX permits the initial setup tick
// before CADisplayLink has delivered its first pulse.
static uint64_t g_hostedConsumedDisplayPulse = UINT64_MAX;
static std::atomic<bool> g_hostedLayerReady(false);
static CADisplayLink *g_hostedDisplayLink = nil;
static CGFloat g_hostedPortraitNotchHeight = 0.0;

// Persistent AOV layer pool. Each frame only changes position, contents and
// visibility inside a disabled-actions transaction.
static UIImageView *g_hostedLQHeroViews[5] = {};
static UIImageView *g_hostedLQMinimapViews[5] = {};
// Keep the last good marker for a short grace window so transient geometry
// misses cannot make the minimap ESP blink off for a frame.
static CGPoint g_hostedLQHeroLastMinimapPositions[5] = {};
static BOOL g_hostedLQHeroHasMinimapPosition[5] = {};
static uint64_t g_hostedLQHeroMinimapLastSeen[5] = {};
static UIImageView *g_hostedLQStatusHeroViews[5] = {};
static CALayer *g_hostedLQStatusDimOverlays[5] = {};
static CATextLayer *g_hostedLQStatusReviveLabels[5] = {};
static CALayer *g_hostedLQStatusHpBg[5] = {};
static CALayer *g_hostedLQStatusHpFill[5] = {};
static int32_t g_hostedLQStatusMaxHp[5] = {};
static CATextLayer *g_hostedLQHealthLabels[5] = {};
static CATextLayer *g_hostedLQSummonerLabels[5][2] = {};
static CALayer *g_hostedLQSummonerIcons[5][2] = {};
static CALayer *g_hostedLQSummonerDimOverlays[5][2] = {};
static CATextLayer *g_hostedLQSummonerCodeLabels[5][2] = {};
static CALayer *g_hostedLQSkillIcons[5][3] = {};
static CALayer *g_hostedLQSkillDimOverlays[5][3] = {};
static CATextLayer *g_hostedLQSkillLabels[5][3] = {};
static CAShapeLayer *g_hostedLQUltimateDiamonds[5] = {};
static CATextLayer *g_hostedLQUltimateLabels[5] = {};
static CATextLayer *g_hostedLQTalentLabels[5] = {};
static CALayer *g_hostedLQMonsterViews[kDSLQMaxMonsters] = {};
static CATextLayer *g_hostedLQMonsterHealthLabels[kDSLQMaxMonsters] = {};
static CALayer *g_hostedLQMonsterMinimapViews[kDSLQMaxMonsters] = {};
static uint64_t g_hostedLQMonsterActors[kDSLQMaxMonsters] = {};
static uint32_t g_hostedLQMonsterConfigIds[kDSLQMaxMonsters] = {};
static uint64_t g_hostedLQMonsterLastSeen[kDSLQMaxMonsters] = {};
static int32_t g_hostedLQMonsterLastHealth[kDSLQMaxMonsters] = {};
static CGPoint g_hostedLQMonsterLastWorldPositions[kDSLQMaxMonsters] = {};
static CGPoint g_hostedLQMonsterLastMapPositions[kDSLQMaxMonsters] = {};
static BOOL g_hostedLQMonsterHasWorldPosition[kDSLQMaxMonsters] = {};
static BOOL g_hostedLQMonsterHasMapPosition[kDSLQMaxMonsters] = {};
static const CGFloat kDSLQHeroIconSize = 32.5;

static CGFloat ds_hosted_lq_minimap_icon_size(CGFloat screenHeight) {
    CGFloat nativeScale = MAX(UIScreen.mainScreen.nativeScale, 1.0);
    return nativeScale == 2.0 && screenHeight < 500.0
        ? 14.0 : 42.0 / nativeScale;
}

static CGFloat ds_hosted_lq_minimap_center_x(CGFloat gameScreenX,
                                              CGFloat gameScreenWidth,
                                              const float viewport[4],
                                              CGFloat overlayWidth,
                                              CGFloat safeAreaInset,
                                              CGFloat fallbackCenterX,
                                              BOOL *usedRuntime) {
    // RefreshMinimapFinalPos stores WorldToScreenPoint. The game subsequently
    // sends that point through the same form camera's ScreenToWorldPoint, so
    // remove its pixelRect before mapping the viewport coordinate to UIKit.
    CGFloat centerX = gameScreenWidth > 0.0 && viewport[2] > 0.0
        ? ((gameScreenX / gameScreenWidth - viewport[0]) / viewport[2]) *
              overlayWidth + safeAreaInset * 0.5
        : NAN;
    BOOL valid = isfinite(centerX) && centerX > 0.0;
    if (usedRuntime) *usedRuntime = valid;
    return valid ? centerX : fallbackCenterX;
}

static CGFloat ds_hosted_lq_minimap_center_y(CGFloat mapHeight,
                                              int32_t roomType,
                                              CGFloat gameScreenY,
                                              CGFloat gameScreenHeight,
                                              const float viewport[4],
                                              CGFloat overlayHeight,
                                              BOOL *usedRuntime) {
    // mmFinalScreenPos.y is the game's actual minimap anchor. It includes
    // layout choices such as moving the shop to the right; only the fallback
    // differs by map type. The hosted overlay's axes are manually rotated, so
    // convert the form-camera viewport's bottom-origin Y to UIKit's top-origin.
    if (isfinite(gameScreenY) && gameScreenY > 0.0 &&
        viewport[3] > 0.0 && gameScreenHeight > 0.0 &&
        overlayHeight > 0.0) {
        CGFloat viewportY =
            (gameScreenY / gameScreenHeight - viewport[1]) / viewport[3];
        // RefreshMinimapFinalPos projects mmUGUIRoot's lower pivot. Marker
        // offsets, however, are relative to the map center.
        CGFloat centerY = (1.0 - viewportY) * overlayHeight -
                          mapHeight * 0.5;
        if (isfinite(centerY) && centerY >= 0.0) {
            if (usedRuntime) *usedRuntime = YES;
            return centerY;
        }
    }
    if (usedRuntime) *usedRuntime = NO;
    if (roomType == 3) return mapHeight * 0.75 + 18.0;
    return mapHeight * 0.5 + 1.0;
}

static CGFloat ds_hosted_lq_minimap_layout_y_correction(
    int32_t storePosMode,
    CGFloat mapHeight,
    CGFloat rawAnchorY,
    CGFloat nodeRatio,
    CGFloat screenToLayerY) {
    CGFloat anchorHalfHeight = fabs(rawAnchorY) *
                               nodeRatio * screenToLayerY;
    CGFloat correction = mapHeight * 0.5 - anchorHalfHeight;
    if (!isfinite(correction) || fabs(correction) >= mapHeight * 0.1) {
        correction = 0.0;
    }

    if (storePosMode == 0) {
        // The store-left layout clips the outer minimap root at the top.
        CGFloat layoutRemainder = mapHeight - fabs(rawAnchorY);
        if (isfinite(layoutRemainder) && layoutRemainder > 0.0 &&
            layoutRemainder < mapHeight * 0.5) {
            correction += layoutRemainder * 0.5;
        }
    } else if (storePosMode == 1) {
        // The right-store minimap's visible content pivot sits one point above
        // the outer root returned by RefreshMinimapFinalPos.
        correction += 1.0;
    }
    return correction;
}

typedef struct {
    BOOL valid;
    CGFloat scaleX;
    CGFloat scaleY;
    CGFloat mapWidth;
    CGFloat mapHeight;
    CGPoint baseCenter;
    CGPoint markerCenter;
} DSHostedLQMinimapLayout;

// Runtime minimap geometry is identical for every hero and monster in one
// projection frame. Build its screen transform once, then share it across both
// render passes. The manual offset moves only minimap markers; status/cooldown
// widgets keep using baseCenter and remain in their original screen position.
static DSHostedLQMinimapLayout ds_hosted_lq_minimap_layout(
    CGFloat gameScreenWidth,
    CGFloat gameScreenHeight,
    const float viewport[4],
    CGFloat mapWidthPixels,
    CGFloat mapHeightPixels,
    CGFloat gameCenterX,
    CGFloat gameCenterY,
    CGFloat rawAnchorY,
    int32_t storePosMode,
    int32_t roomType,
    CGFloat overlayWidth,
    CGFloat overlayHeight,
    CGFloat runtimeMinimapInset) {
    DSHostedLQMinimapLayout layout = {};
    if (!viewport || !isfinite(gameScreenWidth) ||
        !isfinite(gameScreenHeight) || !isfinite(mapWidthPixels) ||
        !isfinite(mapHeightPixels) || gameScreenWidth <= 0.0 ||
        gameScreenHeight <= 0.0 || viewport[2] <= 0.0f ||
        viewport[3] <= 0.0f || mapWidthPixels <= 0.0 ||
        mapHeightPixels <= 0.0 || overlayWidth <= 0.0 ||
        overlayHeight <= 0.0) {
        return layout;
    }

    layout.scaleX = overlayWidth / (gameScreenWidth * viewport[2]);
    layout.scaleY = overlayHeight / (gameScreenHeight * viewport[3]);
    layout.mapWidth = mapWidthPixels * layout.scaleX;
    layout.mapHeight = mapHeightPixels * layout.scaleY;
    if (!isfinite(layout.scaleX) || !isfinite(layout.scaleY) ||
        !isfinite(layout.mapWidth) || !isfinite(layout.mapHeight) ||
        layout.scaleX <= 0.0 || layout.scaleY <= 0.0 ||
        layout.mapWidth <= 0.0 || layout.mapHeight <= 0.0) {
        DSHostedLQMinimapLayout empty = {};
        return empty;
    }

    CGFloat fallbackCenterX = runtimeMinimapInset + layout.mapWidth * 0.5;
    layout.baseCenter.x = ds_hosted_lq_minimap_center_x(
        gameCenterX, gameScreenWidth, viewport, overlayWidth,
        runtimeMinimapInset, fallbackCenterX, nullptr);
    BOOL usedRuntimeCenterY = NO;
    layout.baseCenter.y = ds_hosted_lq_minimap_center_y(
        layout.mapHeight, roomType, gameCenterY, gameScreenHeight,
        viewport, overlayHeight, &usedRuntimeCenterY);
    if (usedRuntimeCenterY) {
        CGFloat nodeRatio = MIN(gameScreenWidth / 1136.0,
                                gameScreenHeight / 640.0);
        layout.baseCenter.y -= ds_hosted_lq_minimap_layout_y_correction(
            storePosMode, layout.mapHeight, rawAnchorY, nodeRatio,
            layout.scaleY);
    }

    CGPoint offset = ds_hosted_minimap_offset();
    layout.markerCenter = CGPointMake(layout.baseCenter.x + offset.x,
                                      layout.baseCenter.y + offset.y);
    layout.valid = isfinite(layout.baseCenter.x) &&
                   isfinite(layout.baseCenter.y) &&
                   isfinite(layout.markerCenter.x) &&
                   isfinite(layout.markerCenter.y);
    return layout;
}
static int32_t g_hostedLQLastHealth[5] = {};
static uint32_t g_hostedLQHeroConfigIds[5] = {};
static uint32_t g_hostedLQHeroRequestedConfigIds[5] = {};
static uint32_t g_hostedLQHeroPlayerIds[5] = {};
static uint64_t g_hostedLQHeroActors[5] = {};
static uint64_t g_hostedLQHeroLastSeen[5] = {};
static uint64_t g_hostedLQHeroLastImageAttempt[5] = {};
static CGPoint g_hostedLQHeroLastPositions[5] = {};
static BOOL g_hostedLQHeroHasPosition[5] = {};
static uint64_t g_hostedLQSlotEpoch = 0;
static uint64_t g_hostedLQRenderSequence = 0;

static os_unfair_lock g_hostedLQHeroImageCacheLock = OS_UNFAIR_LOCK_INIT;
static std::atomic_bool g_dslqAllHeroImagesPrewarmStarted(false);

typedef struct {
    uint32_t magic;
    uint32_t version;
    uint32_t width;
    uint32_t height;
    uint32_t bytesPerRow;
    uint64_t payloadSize;
} DSLQDecodedImageCacheHeader;

static const uint32_t kDSLQDecodedImageCacheMagic = 0x44535149U;
static const uint32_t kDSLQDecodedImageCacheVersion = 1U;

static NSString *ds_lq_decoded_image_cache_directory(void) {
    static NSString *directory;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(
            NSDocumentDirectory, NSUserDomainMask, YES);
        NSString *base = paths.firstObject ?: NSTemporaryDirectory();
        directory = [[base stringByAppendingPathComponent:
            @"DarkSpeed/HeroImageCache"] copy];
        [[NSFileManager defaultManager] createDirectoryAtPath:directory
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
    });
    return directory;
}

static NSString *ds_lq_decoded_image_cache_path(uint32_t heroId) {
    if (!heroId) return nil;
    return [ds_lq_decoded_image_cache_directory()
        stringByAppendingPathComponent:
            [NSString stringWithFormat:@"hero_%u.rgba", heroId]];
}

static UIImage *ds_lq_load_decoded_image_from_disk(uint32_t heroId) {
    NSString *path = ds_lq_decoded_image_cache_path(heroId);
    if (!path) return nil;
    NSData *file = [NSData dataWithContentsOfFile:path
                                          options:NSDataReadingMappedIfSafe
                                            error:nil];
    if (!file || file.length < sizeof(DSLQDecodedImageCacheHeader)) return nil;

    DSLQDecodedImageCacheHeader header = {};
    memcpy(&header, file.bytes, sizeof(header));
    if (header.magic != kDSLQDecodedImageCacheMagic ||
        header.version != kDSLQDecodedImageCacheVersion ||
        !header.width || !header.height ||
        header.width > 4096 || header.height > 4096 ||
        header.bytesPerRow < header.width * 4U ||
        header.payloadSize != (uint64_t)header.bytesPerRow * header.height ||
        header.payloadSize > SIZE_MAX ||
        file.length != sizeof(header) + (NSUInteger)header.payloadSize) {
        return nil;
    }

    NSData *payload = [file subdataWithRange:NSMakeRange(
        sizeof(header), (NSUInteger)header.payloadSize)];
    CGDataProviderRef provider = CGDataProviderCreateWithCFData(
        (__bridge CFDataRef)payload);
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGImageRef cgImage = provider && colorSpace
        ? CGImageCreate(header.width, header.height, 8, 32,
                        header.bytesPerRow, colorSpace,
                        kCGImageAlphaPremultipliedLast |
                            kCGBitmapByteOrder32Big,
                        provider, NULL, false, kCGRenderingIntentDefault)
        : NULL;
    if (provider) CGDataProviderRelease(provider);
    if (colorSpace) CGColorSpaceRelease(colorSpace);
    if (!cgImage) return nil;
    UIImage *image = [UIImage imageWithCGImage:cgImage scale:1.0
                                   orientation:UIImageOrientationUp];
    CGImageRelease(cgImage);
    return image;
}

static void ds_lq_store_decoded_image_to_disk(uint32_t heroId,
                                               size_t width,
                                               size_t height,
                                               size_t bytesPerRow,
                                               const void *pixels) {
    if (!heroId || !pixels || !width || !height ||
        width > UINT32_MAX || height > UINT32_MAX ||
        bytesPerRow < width * 4 || bytesPerRow > UINT32_MAX ||
        height > SIZE_MAX / bytesPerRow) return;
    size_t payloadSize = bytesPerRow * height;
    if (payloadSize > UINT64_MAX) return;
    DSLQDecodedImageCacheHeader header = {
        kDSLQDecodedImageCacheMagic,
        kDSLQDecodedImageCacheVersion,
        (uint32_t)width,
        (uint32_t)height,
        (uint32_t)bytesPerRow,
        (uint64_t)payloadSize
    };
    NSMutableData *file = [NSMutableData dataWithCapacity:
        sizeof(header) + payloadSize];
    [file appendBytes:&header length:sizeof(header)];
    [file appendBytes:pixels length:payloadSize];
    NSString *path = ds_lq_decoded_image_cache_path(heroId);
    if (path) [file writeToFile:path options:NSDataWritingAtomic error:nil];
}

static NSMutableDictionary<NSNumber *, UIImage *> *ds_lq_hero_image_cache(void) {
    static NSMutableDictionary<NSNumber *, UIImage *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [NSMutableDictionary dictionaryWithCapacity:160];
    });
    return cache;
}

static UIImage *ds_lq_hero_image(uint32_t heroId) {
    if (!heroId) return nil;
    NSMutableDictionary<NSNumber *, UIImage *> *cache = ds_lq_hero_image_cache();
    NSNumber *key = @(heroId);
    os_unfair_lock_lock(&g_hostedLQHeroImageCacheLock);
    UIImage *image = cache[key];
    os_unfair_lock_unlock(&g_hostedLQHeroImageCacheLock);
    return image;
}

static UIImage *ds_lq_decode_hero_image(uint32_t heroId) {
    if (!heroId) return nil;
    UIImage *cached = ds_lq_hero_image(heroId);
    if (cached) return cached;

    UIImage *diskCached = ds_lq_load_decoded_image_from_disk(heroId);
    if (diskCached) {
        NSMutableDictionary<NSNumber *, UIImage *> *cache =
            ds_lq_hero_image_cache();
        NSNumber *key = @(heroId);
        os_unfair_lock_lock(&g_hostedLQHeroImageCacheLock);
        UIImage *existing = cache[key];
        if (!existing) cache[key] = diskCached;
        os_unfair_lock_unlock(&g_hostedLQHeroImageCacheLock);
        return existing ?: diskCached;
    }

    UIImage *image = nil;
    for (size_t i = 0; i < sizeof(heroArray) / sizeof(heroArray[0]); i++) {
        if ((uint32_t)heroArray[i].heroid != heroId) continue;
        NSData *data = [NSData dataWithBytesNoCopy:heroArray[i].data
                                            length:heroArray[i].size
                                      freeWhenDone:NO];
        image = [UIImage imageWithData:data];
        break;
    }
    if (!image) {
        UIGraphicsImageRenderer *renderer =
            [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(64.0, 64.0)];
        image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            CGRect rect = CGRectMake(0.0, 0.0, 64.0, 64.0);
            [[UIColor colorWithRed:0.14 green:0.08 blue:0.20 alpha:1.0] setFill];
            CGContextFillEllipseInRect(ctx.CGContext, rect);
            [[UIColor colorWithRed:0.78 green:0.25 blue:0.92 alpha:1.0] setStroke];
            CGContextSetLineWidth(ctx.CGContext, 4.0);
            CGContextStrokeEllipseInRect(ctx.CGContext, CGRectInset(rect, 2.0, 2.0));
            NSString *label = [NSString stringWithFormat:@"%u", heroId];
            UIFont *font = [UIFont boldSystemFontOfSize:(label.length > 3 ? 16.0 : 20.0)];
            NSDictionary *attrs = @{
                NSFontAttributeName: font,
                NSForegroundColorAttributeName: UIColor.whiteColor,
            };
            CGSize sz = [label sizeWithAttributes:attrs];
            [label drawAtPoint:CGPointMake((64.0 - sz.width) * 0.5,
                                           (64.0 - sz.height) * 0.5)
                withAttributes:attrs];
        }];
        if (!image) return nil;
    }

    // Force bitmap decode away from the display callback. CALayer uses the
    // CGImage pixels directly, so UIImage's logical scale is not relevant.
    CGImageRef source = image.CGImage;
    size_t width = source ? CGImageGetWidth(source) : 0;
    size_t height = source ? CGImageGetHeight(source) : 0;
    if (source && width && height && width <= SIZE_MAX / 4) {
        CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
        CGContextRef context = colorSpace
            ? CGBitmapContextCreate(NULL, width, height, 8, width * 4,
                                    colorSpace,
                                    kCGImageAlphaPremultipliedLast |
                                        kCGBitmapByteOrder32Big)
            : NULL;
        if (context) {
            CGContextSetBlendMode(context, kCGBlendModeCopy);
            CGContextDrawImage(context, CGRectMake(0, 0, width, height),
                               source);
            ds_lq_store_decoded_image_to_disk(
                heroId, width, height, width * 4,
                CGBitmapContextGetData(context));
            CGImageRef decoded = CGBitmapContextCreateImage(context);
            if (decoded) {
                image = [UIImage imageWithCGImage:decoded];
                CGImageRelease(decoded);
            }
            CGContextRelease(context);
        }
        if (colorSpace) CGColorSpaceRelease(colorSpace);
    }

    NSMutableDictionary<NSNumber *, UIImage *> *cache = ds_lq_hero_image_cache();
    NSNumber *key = @(heroId);
    os_unfair_lock_lock(&g_hostedLQHeroImageCacheLock);
    UIImage *existing = cache[key];
    if (!existing) cache[key] = image;
    os_unfair_lock_unlock(&g_hostedLQHeroImageCacheLock);
    return existing ?: image;
}

typedef struct {
    int count;
    uint32_t heroIds[kDSLQMaxEnemies];
} DSLQHeroImagePrewarmRequest;

static dispatch_queue_t ds_lq_hero_image_prewarm_queue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.darkspeed.lq.hero-images",
                                      DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

static void ds_lq_prewarm_hero_images(const uint32_t *heroIds, int count) {
    DSLQHeroImagePrewarmRequest request = {};
    request.count = MIN(MAX(count, 0), kDSLQMaxEnemies);
    for (int i = 0; i < request.count; i++) request.heroIds[i] = heroIds[i];
    dispatch_async(ds_lq_hero_image_prewarm_queue(), ^{
        @autoreleasepool {
            for (int i = 0; i < request.count; i++)
                (void)ds_lq_decode_hero_image(request.heroIds[i]);
        }
    });
}

static void ds_lq_prewarm_all_hero_images(void) {
    bool expected = false;
    if (!g_dslqAllHeroImagesPrewarmStarted.compare_exchange_strong(
            expected, true, std::memory_order_acq_rel)) return;
    dispatch_async(ds_lq_hero_image_prewarm_queue(), ^{
        @autoreleasepool {
            const size_t count = sizeof(heroArray) / sizeof(heroArray[0]);
            for (size_t i = 0; i < count; i++)
                (void)ds_lq_decode_hero_image((uint32_t)heroArray[i].heroid);
        }
    });
}

static void ds_hosted_consume_render_snapshot(bool fallback,
                                              double timestamp,
                                              double targetTimestamp,
                                              double startedAt);

static void ds_hosted_configure_display_link(CADisplayLink *displayLink) {
    if (!displayLink) return;
    NSInteger maximum = MAX((NSInteger)UIScreen.mainScreen.maximumFramesPerSecond,
                            (NSInteger)30);
    g_hostedMaximumFrameRate.store((uint32_t)maximum,
                                   std::memory_order_release);
    displayLink.preferredFramesPerSecond = maximum;
    if (@available(iOS 15.0, *)) {
        displayLink.preferredFrameRateRange =
            CAFrameRateRangeMake(30.0, (float)maximum, (float)maximum);
    }
}

@interface DSHostedDisplayLinkDriver : NSObject
- (void)displayLinkDidFire:(CADisplayLink *)displayLink;
@end

@implementation DSHostedDisplayLinkDriver
- (void)displayLinkDidFire:(CADisplayLink *)displayLink {
    double startedAt = CACurrentMediaTime();
    g_hostedDisplayPulse.fetch_add(1, std::memory_order_release);
    g_hostedLastDisplayLinkTick.store(startedAt, std::memory_order_relaxed);
    ds_hosted_consume_render_snapshot(false, displayLink.timestamp,
                                      displayLink.targetTimestamp, startedAt);
    g_hostedLastDisplayLinkTick.store(CACurrentMediaTime(),
                                      std::memory_order_relaxed);
}
@end

static DSHostedDisplayLinkDriver *g_hostedDisplayLinkDriver = nil;

static void ds_hosted_apply_orientation(UIInterfaceOrientation orientation) {
    if (!g_hostedLayer || (int)orientation == g_hostedLastOrientation) return;
    g_hostedLastOrientation = (int)orientation;
    // Viewport and projection are orientation-dependent; the match epoch does
    // not change on rotation, so drop the cached frame and re-read the camera.
    ds_lq_invalidate_projection_for_orientation();
    CGRect windowBounds = g_hostedWindow.bounds;
    if (UIInterfaceOrientationIsLandscape(orientation)) {
        g_hostedLayer.bounds = CGRectMake(0, 0, windowBounds.size.height,
                                          windowBounds.size.width);
        g_hostedLayer.position = CGPointMake(windowBounds.size.width * 0.5,
                                             windowBounds.size.height * 0.5);
        double angle = orientation == UIInterfaceOrientationLandscapeLeft
            ? -M_PI_2 : M_PI_2;
        g_hostedLayer.affineTransform = CGAffineTransformMakeRotation(angle);
    } else {
        g_hostedLayer.bounds = windowBounds;
        g_hostedLayer.position = CGPointMake(windowBounds.size.width * 0.5,
                                             windowBounds.size.height * 0.5);
        g_hostedLayer.affineTransform = CGAffineTransformIdentity;
    }
    if (g_hostedMenuViewController &&
        (int)orientation != g_hostedMenuLastOrientation) {
        g_hostedMenuLastOrientation = (int)orientation;
        [g_hostedMenuViewController dsApplyOrientation];
    }
}

#pragma mark - AOV icon render

static void ds_hosted_lq_hide_all(void) {
    for (int i = 0; i < kDSLQMaxEnemies; i++) {
        UIImageView *view = g_hostedLQHeroViews[i];
        if (view && !view.hidden) view.hidden = YES;
        UIImageView *minimapView = g_hostedLQMinimapViews[i];
        if (minimapView && !minimapView.hidden) minimapView.hidden = YES;
        g_hostedLQHeroHasMinimapPosition[i] = NO;
        UIImageView *statusView = g_hostedLQStatusHeroViews[i];
        if (statusView && !statusView.hidden) statusView.hidden = YES;
        if (g_hostedLQStatusDimOverlays[i])
            g_hostedLQStatusDimOverlays[i].hidden = YES;
        if (g_hostedLQStatusReviveLabels[i])
            g_hostedLQStatusReviveLabels[i].hidden = YES;
        if (g_hostedLQStatusHpBg[i])
            g_hostedLQStatusHpBg[i].hidden = YES;
        if (g_hostedLQStatusHpFill[i])
            g_hostedLQStatusHpFill[i].hidden = YES;
        if (g_hostedLQHealthLabels[i])
            g_hostedLQHealthLabels[i].hidden = YES;
        for (int k = 0; k < 2; k++) {
            if (g_hostedLQSummonerLabels[i][k])
                g_hostedLQSummonerLabels[i][k].hidden = YES;
            if (g_hostedLQSummonerIcons[i][k])
                g_hostedLQSummonerIcons[i][k].hidden = YES;
            if (g_hostedLQSummonerDimOverlays[i][k])
                g_hostedLQSummonerDimOverlays[i][k].hidden = YES;
            if (g_hostedLQSummonerCodeLabels[i][k])
                g_hostedLQSummonerCodeLabels[i][k].hidden = YES;
        }
        for (int k = 0; k < 3; k++) {
            if (g_hostedLQSkillIcons[i][k])
                g_hostedLQSkillIcons[i][k].hidden = YES;
            if (g_hostedLQSkillDimOverlays[i][k])
                g_hostedLQSkillDimOverlays[i][k].hidden = YES;
            if (g_hostedLQSkillLabels[i][k])
                g_hostedLQSkillLabels[i][k].hidden = YES;
        }
        if (g_hostedLQUltimateDiamonds[i])
            g_hostedLQUltimateDiamonds[i].hidden = YES;
        if (g_hostedLQUltimateLabels[i])
            g_hostedLQUltimateLabels[i].hidden = YES;
        if (g_hostedLQTalentLabels[i])
            g_hostedLQTalentLabels[i].hidden = YES;
    }
    for (int i = 0; i < kDSLQMaxMonsters; i++) {
        if (g_hostedLQMonsterViews[i])
            g_hostedLQMonsterViews[i].hidden = YES;
        if (g_hostedLQMonsterHealthLabels[i])
            g_hostedLQMonsterHealthLabels[i].hidden = YES;
        if (g_hostedLQMonsterMinimapViews[i])
            g_hostedLQMonsterMinimapViews[i].hidden = YES;
    }
}

static void ds_hosted_lq_reset_slots(BOOL clearContents) {
    ds_hosted_lq_hide_all();
    memset(g_hostedLQHeroConfigIds, 0, sizeof(g_hostedLQHeroConfigIds));
    memset(g_hostedLQHeroRequestedConfigIds, 0,
           sizeof(g_hostedLQHeroRequestedConfigIds));
    memset(g_hostedLQHeroPlayerIds, 0, sizeof(g_hostedLQHeroPlayerIds));
    memset(g_hostedLQHeroActors, 0, sizeof(g_hostedLQHeroActors));
    memset(g_hostedLQHeroLastSeen, 0, sizeof(g_hostedLQHeroLastSeen));
    memset(g_hostedLQHeroLastImageAttempt, 0,
           sizeof(g_hostedLQHeroLastImageAttempt));
    memset(g_hostedLQHeroLastPositions, 0,
           sizeof(g_hostedLQHeroLastPositions));
    memset(g_hostedLQHeroHasPosition, 0,
           sizeof(g_hostedLQHeroHasPosition));
    memset(g_hostedLQMonsterActors, 0, sizeof(g_hostedLQMonsterActors));
    memset(g_hostedLQMonsterConfigIds, 0,
           sizeof(g_hostedLQMonsterConfigIds));
    memset(g_hostedLQMonsterLastSeen, 0,
           sizeof(g_hostedLQMonsterLastSeen));
    memset(g_hostedLQMonsterLastWorldPositions, 0,
           sizeof(g_hostedLQMonsterLastWorldPositions));
    memset(g_hostedLQMonsterLastMapPositions, 0,
           sizeof(g_hostedLQMonsterLastMapPositions));
    memset(g_hostedLQMonsterHasWorldPosition, 0,
           sizeof(g_hostedLQMonsterHasWorldPosition));
    memset(g_hostedLQMonsterHasMapPosition, 0,
           sizeof(g_hostedLQMonsterHasMapPosition));
    for (int i = 0; i < kDSLQMaxEnemies; i++) {
        g_hostedLQLastHealth[i] = INT32_MIN;
        g_hostedLQStatusMaxHp[i] = 0;
    }
    for (int i = 0; i < kDSLQMaxMonsters; i++)
        g_hostedLQMonsterLastHealth[i] = INT32_MIN;
    g_hostedLQSlotEpoch = 0;
    g_hostedLQRenderSequence = 0;
    if (clearContents) {
        for (int i = 0; i < kDSLQMaxEnemies; i++) {
            if (g_hostedLQHeroViews[i]) g_hostedLQHeroViews[i].image = nil;
            if (g_hostedLQMinimapViews[i])
                g_hostedLQMinimapViews[i].image = nil;
            if (g_hostedLQStatusHeroViews[i])
                g_hostedLQStatusHeroViews[i].image = nil;
        }
    }
}

static int ds_hosted_lq_slot_for_identity(uint32_t playerId, uint64_t actor,
                                          const BOOL touched[5]) {
    if (playerId) {
        for (int i = 0; i < kDSLQMaxEnemies; i++) {
            if (!touched[i] && g_hostedLQHeroPlayerIds[i] == playerId) return i;
        }
    }
    if (actor) {
        for (int i = 0; i < kDSLQMaxEnemies; i++) {
            if (!touched[i] && g_hostedLQHeroActors[i] == actor) return i;
        }
    }
    for (int i = 0; i < kDSLQMaxEnemies; i++) {
        if (!touched[i] && g_hostedLQHeroPlayerIds[i] == 0 &&
            g_hostedLQHeroActors[i] == 0) return i;
    }
    int oldestSlot = -1;
    uint64_t oldestSeen = UINT64_MAX;
    for (int i = 0; i < kDSLQMaxEnemies; i++) {
        if (!touched[i] && g_hostedLQHeroLastSeen[i] < oldestSeen) {
            oldestSeen = g_hostedLQHeroLastSeen[i];
            oldestSlot = i;
        }
    }
    return oldestSlot;
}

static int ds_hosted_lq_monster_slot_for_actor(
    uint64_t actor, const BOOL touched[kDSLQMaxMonsters]) {
    if (!actor) return -1;
    for (int i = 0; i < kDSLQMaxMonsters; i++) {
        if (!touched[i] && g_hostedLQMonsterActors[i] == actor) return i;
    }
    for (int i = 0; i < kDSLQMaxMonsters; i++) {
        if (!touched[i] && g_hostedLQMonsterActors[i] == 0) return i;
    }
    int oldestSlot = -1;
    uint64_t oldestSeen = UINT64_MAX;
    for (int i = 0; i < kDSLQMaxMonsters; i++) {
        if (!touched[i] && g_hostedLQMonsterLastSeen[i] < oldestSeen) {
            oldestSeen = g_hostedLQMonsterLastSeen[i];
            oldestSlot = i;
        }
    }
    return oldestSlot;
}

static BOOL ds_hosted_lq_monster_buff(uint32_t configId) {
    return configId == 7010 || configId == 7011 ||
           configId == 547010 || configId == 547011;
}

static BOOL ds_hosted_lq_monster_boss(uint32_t configId) {
    return configId == 49 || configId == 7012 || configId == 70093 ||
           configId == 123 ||
           configId == 124 || configId == 70092 || configId == 7024 ||
           configId == 7009;
}

static BOOL ds_hosted_lq_monster_minimap_large(uint32_t configId) {
    return configId == 7010 || configId == 7011 || configId == 7012 ||
           configId == 70093 || configId == 70092 || configId == 7024 ||
           configId == 7009 || configId == 547010 || configId == 547011;
}

static void ds_hosted_lq_apply_cooldowns(const DSLQProjectedHero &hero,
                                         int slot,
                                         const DSHostedLQMinimapLayout &minimapLayout,
                                         BOOL hidden) {
    UIImageView *statusHero = g_hostedLQStatusHeroViews[slot];
    CALayer *statusDim = g_hostedLQStatusDimOverlays[slot];
    CATextLayer *reviveLabel = g_hostedLQStatusReviveLabels[slot];
    CALayer *hpBg = g_hostedLQStatusHpBg[slot];
    CALayer *hpFill = g_hostedLQStatusHpFill[slot];
    CAShapeLayer *diamond = g_hostedLQUltimateDiamonds[slot];
    CATextLayer *ultimate = g_hostedLQUltimateLabels[slot];
    CATextLayer *talent = g_hostedLQTalentLabels[slot];

    if (!minimapLayout.valid || hidden) {
        if (statusHero) statusHero.hidden = YES;
        if (statusDim) statusDim.hidden = YES;
        if (reviveLabel) reviveLabel.hidden = YES;
        if (hpBg) hpBg.hidden = YES;
        if (hpFill) hpFill.hidden = YES;
        if (diamond) diamond.hidden = YES;
        if (ultimate) ultimate.hidden = YES;
        if (talent) talent.hidden = YES;
        return;
    }

    CGFloat iconSize = MIN(MAX(minimapLayout.mapHeight * 0.145, 18.0), 22.0);
    CGFloat gap = iconSize * 0.31;
    CGFloat minimapRight = minimapLayout.baseCenter.x + minimapLayout.mapWidth * 0.5;
    CGFloat minimapTop = minimapLayout.baseCenter.y - minimapLayout.mapHeight * 0.5;
    CGFloat startX = minimapRight + 4.5;
    CGFloat rowTopY = minimapTop + iconSize + 10.0;
    CGPoint position = CGPointMake(
        startX + iconSize * 0.5 + slot * (iconSize + gap),
        rowTopY + iconSize * 0.5);

    BOOL isDead = hero.dead || (hero.hpSampleValid && hero.hp <= 0) ||
                  hero.reviveCooldown > 0;
    if (statusHero) {
        statusHero.frame = CGRectMake(position.x - iconSize * 0.5,
                                      position.y - iconSize * 0.5,
                                      iconSize, iconSize);
        statusHero.layer.cornerRadius = iconSize * 0.5;
        statusHero.hidden = NO;
        if (statusDim) {
            statusDim.frame = statusHero.bounds;
            statusDim.cornerRadius = iconSize * 0.5;
            statusDim.hidden = !isDead;
        }
    }
    if (reviveLabel) {
        BOOL showRevive = isDead && hero.reviveCooldown > 0;
        if (showRevive) {
            NSString *cd = [NSString stringWithFormat:@"%d", hero.reviveCooldown];
            if (![reviveLabel.string isEqualToString:cd])
                reviveLabel.string = cd;
            reviveLabel.frame = CGRectMake(
                position.x - iconSize * 0.5,
                position.y - 7.5,
                iconSize, 15.0);
        }
        reviveLabel.hidden = !showRevive;
    }

    if (hpBg && hpFill) {
        CGFloat barH = 2.8;
        hpBg.frame = CGRectMake(position.x - iconSize * 0.5,
                                position.y + iconSize * 0.5 + 1.5,
                                iconSize, barH);
        hpBg.hidden = NO;
        BOOL hpOK = hero.hpSampleValid && hero.hp > 0 && hero.hp < 100000;
        int32_t liveMaxHp = (hero.maxHpSampleValid && hero.maxHp > 0 &&
                             hero.maxHp < 100000) ? hero.maxHp : 0;
        if (hpOK) {
            if (liveMaxHp > 0) {
                g_hostedLQStatusMaxHp[slot] = liveMaxHp;
            } else if (hero.hp > g_hostedLQStatusMaxHp[slot] &&
                       (g_hostedLQStatusMaxHp[slot] == 0 ||
                        hero.hp <= g_hostedLQStatusMaxHp[slot] * 3)) {
                g_hostedLQStatusMaxHp[slot] = hero.hp;
            }
            int32_t maxHp = MAX(g_hostedLQStatusMaxHp[slot], MAX(hero.hp, 1));
            CGFloat ratio = MIN(1.0, MAX(0.0, (CGFloat)hero.hp / (CGFloat)maxHp));
            hpFill.frame = CGRectMake(0.0, 0.0, iconSize * ratio, barH);
            hpFill.hidden = NO;
        } else {
            hpFill.hidden = YES;
        }
    }

    BOOL ultOnCd = hero.ultimateCooldownValid && hero.ultimateCooldown > 0;
    if (diamond) {
        CGFloat diamondSize = MAX(3.5, iconSize * 0.17);
        CGPoint center = CGPointMake(position.x, position.y - iconSize * 0.5 - 0.5);
        diamond.frame = CGRectMake(center.x - diamondSize - 2.0,
                                   center.y - diamondSize - 2.0,
                                   (diamondSize + 2.0) * 2.0,
                                   (diamondSize + 2.0) * 2.0);
        CGMutablePathRef path = CGPathCreateMutable();
        CGFloat cx = CGRectGetMidX(diamond.bounds);
        CGFloat cy = CGRectGetMidY(diamond.bounds);
        CGPathMoveToPoint(path, NULL, cx, cy - diamondSize);
        CGPathAddLineToPoint(path, NULL, cx + diamondSize, cy);
        CGPathAddLineToPoint(path, NULL, cx, cy + diamondSize);
        CGPathAddLineToPoint(path, NULL, cx - diamondSize, cy);
        CGPathCloseSubpath(path);
        diamond.path = path;
        CGPathRelease(path);
        diamond.lineWidth = 1.2;
        if (ultOnCd) {
            diamond.strokeColor = [UIColor colorWithRed:0.35 green:0.42 blue:0.55 alpha:0.90].CGColor;
            diamond.fillColor = [UIColor colorWithRed:0.10 green:0.13 blue:0.20 alpha:0.95].CGColor;
        } else {
            diamond.strokeColor = [UIColor colorWithRed:175/255.0
                                                   green:238/255.0
                                                    blue:238/255.0 alpha:1.0].CGColor;
            diamond.fillColor = [UIColor colorWithRed:0.12 green:0.90 blue:0.18 alpha:1.0].CGColor;
        }
        diamond.hidden = NO;
        if (ultimate) {
            BOOL showNumber = ultOnCd && !isDead;
            ultimate.string = showNumber
                ? [NSString stringWithFormat:@"%d", hero.ultimateCooldown]
                : @"";
            ultimate.frame = CGRectMake(center.x - 16.0, center.y - 6.0,
                                        32.0, 12.0);
            ultimate.hidden = !showNumber;
        }
    }
    if (talent) {
        talent.hidden = YES;
    }
}

// The AOV batch retains every enemy identity and marks projection rejects as
// invisible. Binding by playerId keeps a hero on the same CALayer at screen
// edges instead of compacting all following heroes into different slots.
static void ds_hosted_apply_lq(void) {
    if (!g_hostedLayer) return;
    if (!ds_lq_show_enemies_enabled()) {
        ds_hosted_lq_hide_all();
        return;
    }
    UIInterfaceOrientation orientation = ds_active_orientation();
    if (!UIInterfaceOrientationIsLandscape(orientation)) {
        ds_hosted_lq_hide_all();
        return;
    }
    DSLQProjectedHero heroes[5] = {};
    uint64_t epoch = 0;
    int count = ds_lq_copy_projected_heroes(heroes, &epoch);
    if (count < 0) return;
    if (count > kDSLQMaxEnemies) count = kDSLQMaxEnemies;
    if (epoch && epoch != g_hostedLQSlotEpoch) {
        ds_hosted_lq_reset_slots(YES);
        g_hostedLQSlotEpoch = epoch;
    }

    BOOL touched[5] = {};
    const CGFloat width = CGRectGetWidth(g_hostedLayer.bounds);
    const CGFloat height = CGRectGetHeight(g_hostedLayer.bounds);
    CGFloat notchHeight = g_hostedPortraitNotchHeight;
    if (notchHeight <= 0.0) {
        UIView *hostedRootView = g_hostedWindow.rootViewController.view;
        notchHeight = CGRectGetMinY(
            hostedRootView.safeAreaLayoutGuide.layoutFrame);
    }
    CGFloat landscapeLeftInset = notchHeight > 30.0 ? 41.0 : 0.0;
    CGFloat runtimeMinimapInset = notchHeight > 30.0 ? notchHeight : 0.0;
    DSHostedLQMinimapLayout minimapLayout = {};
    for (int i = 0; i < count && !minimapLayout.valid; i++) {
        const DSLQProjectedHero &sample = heroes[i];
        minimapLayout = ds_hosted_lq_minimap_layout(
            sample.minimapScreenWidthPx, sample.minimapScreenHeightPx,
            sample.minimapFormCameraViewport, sample.minimapWidthPx,
            sample.minimapHeightPx, sample.minimapCenterXPx,
            sample.minimapCenterYPx, sample.minimapAnchorYPx,
            sample.minimapStorePosMode, sample.minimapRoomType,
            width, height, runtimeMinimapInset);
    }
    ++g_hostedLQRenderSequence;
    for (int i = 0; i < count; i++) {
        const DSLQProjectedHero &hero = heroes[i];
        int slot = ds_hosted_lq_slot_for_identity(hero.playerId, hero.actor,
                                                   touched);
        if (slot < 0) continue;
        touched[slot] = YES;
        bool identityChanged =
            g_hostedLQHeroPlayerIds[slot] != hero.playerId ||
            g_hostedLQHeroActors[slot] != hero.actor;
        g_hostedLQHeroPlayerIds[slot] = hero.playerId;
        g_hostedLQHeroActors[slot] = hero.actor;
        g_hostedLQHeroLastSeen[slot] = g_hostedLQRenderSequence;
        if (identityChanged) {
            g_hostedLQHeroHasPosition[slot] = NO;
            g_hostedLQStatusMaxHp[slot] = 0;
        }

        UIImageView *view = g_hostedLQHeroViews[slot];
        UIImageView *minimapView = g_hostedLQMinimapViews[slot];
        UIImageView *statusView = g_hostedLQStatusHeroViews[slot];
        if (!view) continue;
        if (g_hostedLQHeroRequestedConfigIds[slot] != hero.configId) {
            g_hostedLQHeroRequestedConfigIds[slot] = hero.configId;
            g_hostedLQHeroConfigIds[slot] = 0;
            g_hostedLQHeroLastImageAttempt[slot] = 0;
            view.image = nil;
            if (minimapView) minimapView.image = nil;
            if (statusView) statusView.image = nil;
        }
        // Image decode/prewarm is metadata work. Retry a missing cache entry
        // at a bounded cadence instead of taking the cache lock every display
        // callback while still allowing an asynchronous prewarm to complete.
        bool imageMissing = hero.configId != 0 &&
            (g_hostedLQHeroConfigIds[slot] != hero.configId ||
             view.image == nil);
        if (imageMissing &&
            (g_hostedLQHeroLastImageAttempt[slot] == 0 ||
             g_hostedLQRenderSequence -
                 g_hostedLQHeroLastImageAttempt[slot] >= 4)) {
            UIImage *image = ds_lq_hero_image(hero.configId);
            g_hostedLQHeroLastImageAttempt[slot] = g_hostedLQRenderSequence;
            if (image) {
                view.image = image;
                if (minimapView) minimapView.image = image;
                if (statusView) statusView.image = image;
                g_hostedLQHeroConfigIds[slot] = hero.configId;
            }
        }
        BOOL projected = hero.visible;
        BOOL heroHidden = !projected || hero.inSight || view.image == nil;
        CGPoint heroPosition = g_hostedLQHeroLastPositions[slot];
        if (projected) {
            CGPoint position = CGPointMake(hero.u * width, hero.v * height);
            heroPosition = position;
            const CGFloat iconSize = kDSLQHeroIconSize;
            CATextLayer *healthLabel = g_hostedLQHealthLabels[slot];
            if (!heroHidden) {
                if (!g_hostedLQHeroHasPosition[slot] ||
                    !CGPointEqualToPoint(g_hostedLQHeroLastPositions[slot],
                                         position)) {
                    view.frame = CGRectMake(position.x - iconSize * 0.5,
                                            position.y - iconSize * 0.5,
                                            iconSize, iconSize);
                    g_hostedLQHeroLastPositions[slot] = position;
                    g_hostedLQHeroHasPosition[slot] = YES;
                }
                if (hero.hpSampleValid && hero.hp > 0 && healthLabel) {
                    if (g_hostedLQLastHealth[slot] != hero.hp) {
                        healthLabel.string = [NSString stringWithFormat:@"%d",
                                                                      hero.hp];
                        g_hostedLQLastHealth[slot] = hero.hp;
                    }
                    healthLabel.frame = CGRectMake(
                        position.x - 36.0, position.y - iconSize * 0.5 - 20.0,
                        72.0, 18.0);
                    healthLabel.hidden = NO;
                } else {
                    if (healthLabel) healthLabel.hidden = YES;
                }
            } else {
                if (healthLabel) healthLabel.hidden = YES;
            }
            BOOL showSummoner = ds_lq_show_summoner_enabled();
            const CGFloat skillSize = 18.0;
            const CGFloat skillGap = 2.0;
            const CGFloat stackX = position.x + iconSize * 0.5 + 5.0;
            const CGFloat stackTopY =
                position.y - (4.0 * skillSize + 3.0 * skillGap) * 0.5;
            for (int k = 0; k < 3; k++) {
                CALayer *sIcon = g_hostedLQSkillIcons[slot][k];
                CALayer *sDim = g_hostedLQSkillDimOverlays[slot][k];
                CATextLayer *sLabel = g_hostedLQSkillLabels[slot][k];
                if (!sIcon) continue;
                UIImage *sImg = DSLQSkillIconForHeroCached(hero.configId, k);
                if (!sImg && hero.configId != 0) {
                    static UIImage *fallbackSkills[3] = {};
                    if (!fallbackSkills[k]) {
                        UIGraphicsImageRenderer *r =
                            [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(36.0, 36.0)];
                        fallbackSkills[k] = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                            [[UIColor colorWithRed:0.16 green:0.16 blue:0.20 alpha:1.0] setFill];
                            CGContextFillEllipseInRect(ctx.CGContext, CGRectMake(0, 0, 36, 36));
                            NSString *t = [NSString stringWithFormat:@"S%d", k + 1];
                            NSDictionary *a = @{
                                NSFontAttributeName: [UIFont boldSystemFontOfSize:14.0],
                                NSForegroundColorAttributeName: [UIColor colorWithWhite:0.85 alpha:1.0],
                            };
                            CGSize sz = [t sizeWithAttributes:a];
                            [t drawAtPoint:CGPointMake((36.0 - sz.width) * 0.5,
                                                       (36.0 - sz.height) * 0.5)
                                withAttributes:a];
                        }];
                    }
                    sImg = fallbackSkills[k];
                }
                BOOL sValid = sImg != nil;
                sIcon.hidden = !sValid;
                if (!sValid) {
                    if (sDim) sDim.hidden = YES;
                    if (sLabel) sLabel.hidden = YES;
                    continue;
                }
                sIcon.contents = (__bridge id)sImg.CGImage;
                CGFloat itemY = stackTopY + k * (skillSize + skillGap);
                sIcon.frame = CGRectMake(stackX, itemY, skillSize, skillSize);
                sIcon.cornerRadius = skillSize * 0.5;
                BOOL cooling = hero.skillCooldownValid[k] &&
                               hero.skillCooldown[k] > 0;
                sIcon.borderWidth = 0.8;
                sIcon.borderColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                if (sDim) {
                    sDim.frame = sIcon.bounds;
                    sDim.hidden = !cooling;
                }
                if (sLabel) {
                    if (cooling) {
                        NSString *cd = [NSString stringWithFormat:@"%d",
                                        hero.skillCooldown[k]];
                        if (![sLabel.string isEqualToString:cd])
                            sLabel.string = cd;
                        sLabel.frame = CGRectMake(
                            stackX, itemY + (skillSize - 13.0) * 0.5,
                            skillSize, 13.0);
                    }
                    sLabel.hidden = !cooling;
                }
            }
            // Slot 4 reports inconsistent/bogus spell data on this build;
            // only slot 5 (the right-hand icon) is reliable.
            if (g_hostedLQSummonerIcons[slot][0])
                g_hostedLQSummonerIcons[slot][0].hidden = YES;
            if (g_hostedLQSummonerDimOverlays[slot][0])
                g_hostedLQSummonerDimOverlays[slot][0].hidden = YES;
            if (g_hostedLQSummonerLabels[slot][0])
                g_hostedLQSummonerLabels[slot][0].hidden = YES;
            if (g_hostedLQSummonerCodeLabels[slot][0])
                g_hostedLQSummonerCodeLabels[slot][0].hidden = YES;
            for (int k = 1; k < 2; k++) {
                CATextLayer *summonerLabel = g_hostedLQSummonerLabels[slot][k];
                if (!summonerLabel) continue;
                uint8_t summonerType = DSLQSummonerResolvedType(
                    hero.summonerSkillId[k], hero.summonerType[k]);
                BOOL valid = showSummoner && hero.summonerValid[k] &&
                             hero.summonerSkillId[k] != 0 &&
                             DSLQSummonerKnownType(summonerType);
                CALayer *icon = g_hostedLQSummonerIcons[slot][k];
                CALayer *dimOverlay = g_hostedLQSummonerDimOverlays[slot][k];
                CATextLayer *codeLabel = g_hostedLQSummonerCodeLabels[slot][k];
                icon.hidden = !valid;
                if (codeLabel) codeLabel.hidden = YES;
                BOOL cooling = valid && hero.summonerCooldown[k] > 0;
                if (dimOverlay) dimOverlay.hidden = !cooling;
                summonerLabel.hidden = !cooling;
                if (!valid) continue;
                UIImage *spellIcon =
                    DSLQSummonerIconForTypeCached(summonerType);
                icon.contents = spellIcon
                    ? (__bridge id)spellIcon.CGImage : nil;
                NSString *countdown = [NSString stringWithFormat:@"%d",
                                       hero.summonerCooldown[k]];
                if (![summonerLabel.string isEqualToString:countdown])
                    summonerLabel.string = countdown;
                CGFloat iconY = stackTopY + 3.0 * (skillSize + skillGap);
                icon.frame = CGRectMake(stackX, iconY, skillSize, skillSize);
                icon.cornerRadius = skillSize * 0.5;
                icon.borderWidth = 0.8;
                icon.borderColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                if (dimOverlay) dimOverlay.frame = icon.bounds;
                summonerLabel.frame = CGRectMake(
                    stackX, iconY + (skillSize - 13.0) * 0.5,
                    skillSize, 13.0);
            }
        } else {
            if (g_hostedLQHealthLabels[slot])
                g_hostedLQHealthLabels[slot].hidden = YES;
            for (int k = 0; k < 3; k++) {
                if (g_hostedLQSkillIcons[slot][k])
                    g_hostedLQSkillIcons[slot][k].hidden = YES;
                if (g_hostedLQSkillDimOverlays[slot][k])
                    g_hostedLQSkillDimOverlays[slot][k].hidden = YES;
                if (g_hostedLQSkillLabels[slot][k])
                    g_hostedLQSkillLabels[slot][k].hidden = YES;
            }
            for (int k = 0; k < 2; k++) {
                if (g_hostedLQSummonerLabels[slot][k])
                    g_hostedLQSummonerLabels[slot][k].hidden = YES;
                if (g_hostedLQSummonerIcons[slot][k])
                    g_hostedLQSummonerIcons[slot][k].hidden = YES;
                if (g_hostedLQSummonerDimOverlays[slot][k])
                    g_hostedLQSummonerDimOverlays[slot][k].hidden = YES;
                if (g_hostedLQSummonerCodeLabels[slot][k])
                    g_hostedLQSummonerCodeLabels[slot][k].hidden = YES;
            }
        }
        if (view.hidden != heroHidden) view.hidden = heroHidden;
        ds_hosted_lq_apply_cooldowns(
            hero, slot, minimapLayout,
            statusView == nil || statusView.image == nil);
        if (identityChanged) g_hostedLQHeroHasMinimapPosition[slot] = NO;
        CGFloat minimapX = 0.0, minimapY = 0.0;
        BOOL freshMinimap = minimapLayout.valid && hero.minimapValid &&
                            minimapView && minimapView.image != nil;
        if (freshMinimap) {
            minimapX = minimapLayout.markerCenter.x +
                       hero.minimapX * minimapLayout.scaleX;
            minimapY = minimapLayout.markerCenter.y +
                       hero.minimapY * minimapLayout.scaleY;
            freshMinimap = minimapX >= 0.0 && minimapX <= width &&
                           minimapY >= 0.0 && minimapY <= height;
        }
        if (freshMinimap) {
            g_hostedLQHeroLastMinimapPositions[slot] =
                CGPointMake(minimapX, minimapY);
            g_hostedLQHeroHasMinimapPosition[slot] = YES;
            g_hostedLQHeroMinimapLastSeen[slot] = g_hostedLQRenderSequence;
        }
        // Brief hold only; the reader now reuses the last valid geometry, so a
        // fresh position is normally available on the next frame.
        BOOL heldMinimap = !freshMinimap &&
            g_hostedLQHeroHasMinimapPosition[slot] &&
            (g_hostedLQRenderSequence -
                g_hostedLQHeroMinimapLastSeen[slot]) <= 12;
        if (heldMinimap) {
            minimapX = g_hostedLQHeroLastMinimapPositions[slot].x;
            minimapY = g_hostedLQHeroLastMinimapPositions[slot].y;
        }
        BOOL minimapHidden = !freshMinimap && !heldMinimap;
        if (!minimapHidden && minimapView) {
            CGFloat minimapIconSize =
                ds_hosted_lq_minimap_icon_size(height);
            minimapView.frame = CGRectMake(
                minimapX - minimapIconSize * 0.5,
                minimapY - minimapIconSize * 0.5,
                minimapIconSize, minimapIconSize);
            minimapView.layer.cornerRadius = minimapIconSize * 0.5;
        }
        if (minimapView && minimapView.hidden != minimapHidden)
            minimapView.hidden = minimapHidden;
    }
    for (int i = 0; i < kDSLQMaxEnemies; i++) {
        if (!touched[i] && g_hostedLQHeroViews[i] &&
            !g_hostedLQHeroViews[i].hidden) {
            g_hostedLQHeroViews[i].hidden = YES;
        }
        if (!touched[i] && g_hostedLQHealthLabels[i])
            g_hostedLQHealthLabels[i].hidden = YES;
        for (int k = 0; k < 3; k++) {
            if (!touched[i] && g_hostedLQSkillIcons[i][k])
                g_hostedLQSkillIcons[i][k].hidden = YES;
            if (!touched[i] && g_hostedLQSkillDimOverlays[i][k])
                g_hostedLQSkillDimOverlays[i][k].hidden = YES;
            if (!touched[i] && g_hostedLQSkillLabels[i][k])
                g_hostedLQSkillLabels[i][k].hidden = YES;
        }
        for (int k = 0; k < 2; k++) {
            if (!touched[i] && g_hostedLQSummonerLabels[i][k])
                g_hostedLQSummonerLabels[i][k].hidden = YES;
            if (!touched[i] && g_hostedLQSummonerIcons[i][k])
                g_hostedLQSummonerIcons[i][k].hidden = YES;
            if (!touched[i] && g_hostedLQSummonerDimOverlays[i][k])
                g_hostedLQSummonerDimOverlays[i][k].hidden = YES;
            if (!touched[i] && g_hostedLQSummonerCodeLabels[i][k])
                g_hostedLQSummonerCodeLabels[i][k].hidden = YES;
        }
        if (!touched[i] && g_hostedLQMinimapViews[i])
            g_hostedLQMinimapViews[i].hidden = YES;
        if (!touched[i]) g_hostedLQHeroHasMinimapPosition[i] = NO;
        if (!touched[i] && g_hostedLQStatusHeroViews[i])
            g_hostedLQStatusHeroViews[i].hidden = YES;
        if (!touched[i] && g_hostedLQStatusDimOverlays[i])
            g_hostedLQStatusDimOverlays[i].hidden = YES;
        if (!touched[i] && g_hostedLQStatusReviveLabels[i])
            g_hostedLQStatusReviveLabels[i].hidden = YES;
        if (!touched[i] && g_hostedLQStatusHpBg[i])
            g_hostedLQStatusHpBg[i].hidden = YES;
        if (!touched[i] && g_hostedLQStatusHpFill[i])
            g_hostedLQStatusHpFill[i].hidden = YES;
        if (!touched[i] && g_hostedLQUltimateDiamonds[i])
            g_hostedLQUltimateDiamonds[i].hidden = YES;
        if (!touched[i] && g_hostedLQUltimateLabels[i])
            g_hostedLQUltimateLabels[i].hidden = YES;
        if (!touched[i] && g_hostedLQTalentLabels[i])
            g_hostedLQTalentLabels[i].hidden = YES;
    }

    DSLQProjectedMonster monsters[kDSLQMaxMonsters] = {};
    uint64_t monsterEpoch = 0;
    int monsterCount = ds_lq_copy_projected_monsters(monsters, &monsterEpoch);
    if (monsterCount >= 0) {
        monsterCount = MIN(monsterCount, kDSLQMaxMonsters);
        BOOL monsterTouched[kDSLQMaxMonsters] = {};
        for (int i = 0; i < monsterCount; i++) {
            const DSLQProjectedMonster *monster = &monsters[i];
            int slot = ds_hosted_lq_monster_slot_for_actor(
                monster->actor, monsterTouched);
            if (slot < 0) continue;
            monsterTouched[slot] = YES;
            BOOL identityChanged =
                g_hostedLQMonsterActors[slot] != monster->actor;
            BOOL configChanged =
                g_hostedLQMonsterConfigIds[slot] != monster->configId;
            if (identityChanged) {
                g_hostedLQMonsterHasWorldPosition[slot] = NO;
                g_hostedLQMonsterHasMapPosition[slot] = NO;
                g_hostedLQMonsterLastHealth[slot] = INT32_MIN;
            }
            g_hostedLQMonsterActors[slot] = monster->actor;
            g_hostedLQMonsterConfigIds[slot] = monster->configId;
            g_hostedLQMonsterLastSeen[slot] = g_hostedLQRenderSequence;

            CALayer *worldDot = g_hostedLQMonsterViews[slot];
            CATextLayer *worldHp = g_hostedLQMonsterHealthLabels[slot];
            CALayer *mapDot = g_hostedLQMonsterMinimapViews[slot];
            BOOL worldHidden = !monster || !monster->visible ||
                monster->u < 0.0f || monster->u > 1.0f ||
                monster->v < 0.0f || monster->v > 1.0f;
            if (worldDot) {
                if (!worldHidden) {
                    CGPoint point = CGPointMake(monster->u * width,
                                                monster->v * height);
                    CGFloat radius = ds_hosted_lq_monster_boss(monster->configId)
                        ? height / 100.0
                        : (ds_hosted_lq_monster_buff(monster->configId)
                           ? height / 150.0 : height / 200.0);
                    if (!g_hostedLQMonsterHasWorldPosition[slot] ||
                        configChanged ||
                        !CGPointEqualToPoint(
                            g_hostedLQMonsterLastWorldPositions[slot], point)) {
                        worldDot.frame = CGRectMake(
                            point.x - radius, point.y - radius,
                            radius * 2.0, radius * 2.0);
                        worldDot.cornerRadius = radius;
                        if (worldHp) {
                            worldHp.frame = CGRectMake(
                                point.x - 70.0, point.y - radius - 20.0,
                                140.0, 18.0);
                            worldHp.fontSize = ds_hosted_lq_monster_boss(
                                monster->configId) ? 15.0 : 12.0;
                            worldHp.foregroundColor =
                                (ds_hosted_lq_monster_buff(monster->configId)
                                     ? UIColor.whiteColor
                                     : UIColor.redColor).CGColor;
                        }
                        g_hostedLQMonsterLastWorldPositions[slot] = point;
                        g_hostedLQMonsterHasWorldPosition[slot] = YES;
                    }
                    if (worldHp) {
                        if (monster->hpSampleValid &&
                            g_hostedLQMonsterLastHealth[slot] != monster->hp) {
                            worldHp.string = [NSString stringWithFormat:@"%d",
                                                                   monster->hp];
                            g_hostedLQMonsterLastHealth[slot] = monster->hp;
                        }
                        BOOL hpHidden = !monster->hpSampleValid;
                        if (worldHp.hidden != hpHidden)
                            worldHp.hidden = hpHidden;
                    }
                } else if (worldHp) {
                    if (!worldHp.hidden) worldHp.hidden = YES;
                }
                if (worldDot.hidden != worldHidden)
                    worldDot.hidden = worldHidden;
            }

            CGFloat mapX = -1.0;
            CGFloat mapY = -1.0;
            if (monster && monster->minimapValid && minimapLayout.valid) {
                mapX = minimapLayout.markerCenter.x +
                       monster->minimapX * minimapLayout.scaleX;
                mapY = minimapLayout.markerCenter.y +
                       monster->minimapY * minimapLayout.scaleY;
            }
            BOOL mapHidden = !minimapLayout.valid || !monster ||
                !monster->minimapValid ||
                mapX < 0.0 || mapX > width || mapY < 0.0 || mapY > height;
            if (mapDot) {
                if (!mapHidden) {
                    CGFloat radius = ds_hosted_lq_monster_minimap_large(
                        monster->configId) ? height / 150.0
                                           : height / 300.0;
                    CGPoint point = CGPointMake(mapX, mapY);
                    if (!g_hostedLQMonsterHasMapPosition[slot] ||
                        configChanged ||
                        !CGPointEqualToPoint(
                            g_hostedLQMonsterLastMapPositions[slot], point)) {
                        mapDot.frame = CGRectMake(
                            mapX - radius, mapY - radius,
                            radius * 2.0, radius * 2.0);
                        mapDot.cornerRadius = radius;
                        g_hostedLQMonsterLastMapPositions[slot] = point;
                        g_hostedLQMonsterHasMapPosition[slot] = YES;
                    }
                }
                if (mapDot.hidden != mapHidden) mapDot.hidden = mapHidden;
            }
        }
        for (int slot = 0; slot < kDSLQMaxMonsters; slot++) {
            if (monsterTouched[slot]) continue;
            if (g_hostedLQMonsterViews[slot] &&
                !g_hostedLQMonsterViews[slot].hidden)
                g_hostedLQMonsterViews[slot].hidden = YES;
            if (g_hostedLQMonsterHealthLabels[slot] &&
                !g_hostedLQMonsterHealthLabels[slot].hidden)
                g_hostedLQMonsterHealthLabels[slot].hidden = YES;
            if (g_hostedLQMonsterMinimapViews[slot] &&
                !g_hostedLQMonsterMinimapViews[slot].hidden)
                g_hostedLQMonsterMinimapViews[slot].hidden = YES;
        }
    }
}

static void ds_hosted_consume_render_snapshot(bool fallback,
                                              double timestamp,
                                              double targetTimestamp,
                                              double startedAt) {
    (void)fallback;
    (void)timestamp;
    (void)targetTimestamp;
    (void)startedAt;
    if (!NSThread.isMainThread || !g_hostedLayer) return;
    DSHostedRenderSnapshot snapshot = {};
    BOOL shouldRender = NO;
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    if (g_hostedPublishedSnapshot >= 0) {
        snapshot = g_hostedSnapshots[g_hostedPublishedSnapshot];
    }
    if (snapshot.generation &&
        snapshot.generation != g_hostedConsumedGeneration) {
        g_hostedConsumedGeneration = snapshot.generation;
        shouldRender = YES;
    }
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    if (!shouldRender) return;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    ds_hosted_apply_orientation(ds_active_orientation());
    ds_hosted_apply_lq();
    [CATransaction commit];
}

static void ds_hosted_publish_render_snapshot(const DSHostedRenderSnapshot &next) {
    BOOL queueFallback = NO;
    uint64_t fallbackToken = 0;
    double now = CACurrentMediaTime();
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    int writeIndex = g_hostedPublishedSnapshot == 0 ? 1 : 0;
    g_hostedSnapshots[writeIndex] = next;
    g_hostedSnapshots[writeIndex].generation = ++g_hostedSnapshotGeneration;
    g_hostedPublishedSnapshot = writeIndex;
    if (now - g_hostedLastDisplayLinkTick.load(std::memory_order_relaxed) > 0.10 &&
        !g_hostedFallbackApplyQueued) {
        g_hostedFallbackApplyQueued = YES;
        fallbackToken = ++g_hostedFallbackToken;
        queueFallback = YES;
    }
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    if (queueFallback) {
        dispatch_async(dispatch_get_main_queue(), ^{
            double startedAt = CACurrentMediaTime();
            os_unfair_lock_lock(&g_hostedSnapshotLock);
            BOOL validToken = g_hostedFallbackApplyQueued &&
                              fallbackToken == g_hostedFallbackToken;
            BOOL displayLinkResumed =
                g_hostedLastDisplayLinkTick.load(std::memory_order_relaxed) > now;
            os_unfair_lock_unlock(&g_hostedSnapshotLock);
            if (validToken && !displayLinkResumed) {
                ds_hosted_consume_render_snapshot(true, 0.0, 0.0, startedAt);
            }
            os_unfair_lock_lock(&g_hostedSnapshotLock);
            if (fallbackToken == g_hostedFallbackToken) {
                g_hostedFallbackApplyQueued = NO;
            }
            os_unfair_lock_unlock(&g_hostedSnapshotLock);
        });
    }
}

// Registration executed INSIDE SpringBoard via the existing RemoteCall — the
// caller's audit token is then SpringBoard's own, so the accessibility-window
// entitlement check passes without any entitlement patching. One-time setup.
static void ds_hosted_overlay_register(unsigned contextId) {
    RemoteCall *process = g_springBoard;
    if (!process || !process.trojanMem || !contextId) return;
    if (g_hostedRemoteController) return;
    uint64_t hostClass = ds_remote_class(process, "SBSAccessibilityWindowHostingController");
    if (!hostClass) return;
    uint64_t host = remote_msg(process, hostClass, ds_remote_sel(process, "alloc"), 0, 0, 0, 0);
    if (!host || !ds_remote_invoke_noarg_on_main(process, host, "init")) return;
    uint32_t cid = contextId;  // signature "v@:Id": unsigned int + double
    double level = 10000010.0;
    DSRemoteArgument args[2] = {
        { &cid, sizeof(cid) },
        { &level, sizeof(level) },
    };
    if (ds_remote_invoke_on_main(process, host,
                                 ds_remote_sel(process, "registerWindowWithContextID:atLevel:"),
                                 args, 2)) {
        g_hostedRemoteController = host;  // keep the controller alive in SpringBoard
        g_hostedSBPid = (pid_t)process.pid;
    }
}

// Main thread, all local UIKit. Returns the window's render-server context id.
static void ds_hosted_overlay_start_display_link(void) {
    if (g_hostedDisplayLink) return;
    g_hostedDisplayLinkDriver = [[DSHostedDisplayLinkDriver alloc] init];
    g_hostedDisplayLink = [CADisplayLink displayLinkWithTarget:g_hostedDisplayLinkDriver
                                                      selector:@selector(displayLinkDidFire:)];
    ds_hosted_configure_display_link(g_hostedDisplayLink);
    [g_hostedDisplayLink addToRunLoop:NSRunLoop.mainRunLoop
                              forMode:NSRunLoopCommonModes];
}

static unsigned ds_hosted_overlay_setup_on_main(void) {
    if (g_hostedLayer) {
        // Paused earlier: window/context/layers survived — just relink frames.
        g_hostedWindow.hidden = NO;
        g_hostedLayerReady.store(true, std::memory_order_release);
        ds_hosted_overlay_start_display_link();
        return g_hostedContextId;
    }
    g_hostedSetupAttempts++;

    // Read the device cutout from the normal app scene before the secure,
    // status-bar-less hosted window becomes key. Keep this value immutable
    // for the lifetime of the overlay; minimap rendering only consumes it.
    g_hostedPortraitNotchHeight = 0.0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateUnattached)
            continue;
        for (UIWindow *candidate in windowScene.windows) {
            // In landscape the device cutout is reported on left/right,
            // not top. Keep the largest safe-area edge as the portrait
            // notch-equivalent used by the manually rotated overlay.
            UIEdgeInsets insets = candidate.safeAreaInsets;
            CGFloat cutout = MAX(MAX(insets.top, insets.bottom),
                                 MAX(insets.left, insets.right));
            g_hostedPortraitNotchHeight = MAX(
                g_hostedPortraitNotchHeight, cutout);
        }
    }

    // Scene-less window (TrollSpeed pattern): this app has no scene manifest,
    // so the window is not tied to any scene's lifecycle.
    CGRect sceneBounds = UIScreen.mainScreen.bounds;
    CGRect content = sceneBounds;
    if (CGRectGetWidth(content) < CGRectGetHeight(content)) {
        content = CGRectMake(0, 0, CGRectGetHeight(content), CGRectGetWidth(content));
    }
    g_hostedContentBounds = content;

    DSESPHostedWindow *window = [[DSESPHostedWindow alloc] initWithFrame:sceneBounds];
    window.backgroundColor = UIColor.clearColor;
    window.windowLevel = 10000010.0;
    DSESPHostedViewController *rootVC = [[DSESPHostedViewController alloc] init];
    window.rootViewController = rootVC;
    UIView *espView = [[UIView alloc] initWithFrame:content];
    espView.userInteractionEnabled = NO;
    espView.opaque = NO;
    espView.clipsToBounds = YES;
    espView.backgroundColor = UIColor.clearColor;
    [rootVC.view addSubview:espView];
    window.hidden = NO;
    [window makeKeyAndVisible];  // forces the render-server context to exist

    unsigned contextId = ((unsigned (*)(id, SEL))objc_msgSend)(window, NSSelectorFromString(@"_contextId"));
    if (!contextId) {
        window.hidden = YES;
        return 0;
    }

    g_hostedWindow = window;
    g_hostedESPView = espView;
    g_hostedLayer = espView.layer;
    g_hostedLayer.contents = nil;

    // AOV-only pool: five persistent hero icons and live-HP text layers.
    {
        NSDictionary *noAnim = @{@"position": [NSNull null], @"hidden": [NSNull null],
                                 @"string": [NSNull null], @"bounds": [NSNull null],
                                 @"frame": [NSNull null], @"backgroundColor": [NSNull null]};
        CGFloat scale = UIScreen.mainScreen.scale;
        CGFloat minimapIconSize = ds_hosted_lq_minimap_icon_size(
            MIN(CGRectGetWidth(content), CGRectGetHeight(content)));
        for (int i = 0; i < kDSLQMaxEnemies; i++) {
            UIImageView *minimapHero = [[UIImageView alloc]
                initWithFrame:CGRectMake(0, 0, minimapIconSize,
                                         minimapIconSize)];
            minimapHero.contentMode = UIViewContentModeScaleAspectFill;
            minimapHero.clipsToBounds = YES;
            minimapHero.layer.cornerRadius = minimapIconSize * 0.5;
            minimapHero.layer.masksToBounds = YES;
            minimapHero.layer.borderWidth = 1.0;
            minimapHero.layer.borderColor = UIColor.redColor.CGColor;
            minimapHero.layer.contentsScale = scale;
            minimapHero.hidden = YES;
            minimapHero.userInteractionEnabled = NO;
            minimapHero.layer.actions = noAnim;
            [g_hostedESPView addSubview:minimapHero];
            g_hostedLQMinimapViews[i] = minimapHero;

            CATextLayer *healthLabel = [CATextLayer layer];
            healthLabel.actions = noAnim;
            healthLabel.contentsScale = scale;
            healthLabel.alignmentMode = kCAAlignmentCenter;
            healthLabel.fontSize = 15.0;
            healthLabel.font = (__bridge CFTypeRef)
                [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
            healthLabel.foregroundColor = UIColor.redColor.CGColor;
            healthLabel.hidden = YES;
            [g_hostedLayer addSublayer:healthLabel];
            g_hostedLQHealthLabels[i] = healthLabel;

            for (int k = 0; k < 3; k++) {
                CALayer *sIcon = [CALayer layer];
                sIcon.actions = noAnim;
                sIcon.contentsScale = scale;
                sIcon.cornerRadius = 9.0;
                sIcon.masksToBounds = YES;
                sIcon.borderWidth = 0.8;
                sIcon.borderColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                sIcon.backgroundColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                sIcon.hidden = YES;
                [g_hostedLayer addSublayer:sIcon];
                g_hostedLQSkillIcons[i][k] = sIcon;

                CALayer *sDim = [CALayer layer];
                sDim.actions = noAnim;
                sDim.contentsScale = scale;
                sDim.backgroundColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                sDim.hidden = YES;
                [sIcon addSublayer:sDim];
                g_hostedLQSkillDimOverlays[i][k] = sDim;

                CATextLayer *sLabel = [CATextLayer layer];
                sLabel.actions = noAnim;
                sLabel.contentsScale = scale;
                sLabel.alignmentMode = kCAAlignmentCenter;
                sLabel.fontSize = 11.0;
                sLabel.font = (__bridge CFTypeRef)
                    [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
                sLabel.foregroundColor = UIColor.whiteColor.CGColor;
                sLabel.hidden = YES;
                [g_hostedLayer addSublayer:sLabel];
                g_hostedLQSkillLabels[i][k] = sLabel;
            }

            for (int k = 0; k < 2; k++) {
                CALayer *icon = [CALayer layer];
                icon.actions = noAnim;
                icon.contentsScale = scale;
                icon.cornerRadius = 9.0;
                icon.masksToBounds = YES;
                icon.borderWidth = 0.8;
                icon.borderColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                icon.backgroundColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                icon.hidden = YES;
                [g_hostedLayer addSublayer:icon];
                g_hostedLQSummonerIcons[i][k] = icon;

                CALayer *dimOverlay = [CALayer layer];
                dimOverlay.actions = noAnim;
                dimOverlay.contentsScale = scale;
                dimOverlay.backgroundColor =
                    [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
                dimOverlay.hidden = YES;
                [icon addSublayer:dimOverlay];
                g_hostedLQSummonerDimOverlays[i][k] = dimOverlay;

                CATextLayer *countdown = [CATextLayer layer];
                countdown.actions = noAnim;
                countdown.contentsScale = scale;
                countdown.alignmentMode = kCAAlignmentCenter;
                countdown.fontSize = 11.0;
                countdown.font = (__bridge CFTypeRef)
                    [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
                countdown.foregroundColor = UIColor.whiteColor.CGColor;
                countdown.hidden = YES;
                [g_hostedLayer addSublayer:countdown];
                g_hostedLQSummonerLabels[i][k] = countdown;

                CATextLayer *code = [CATextLayer layer];
                code.actions = noAnim;
                code.contentsScale = scale;
                code.alignmentMode = kCAAlignmentCenter;
                code.fontSize = 8.0;
                code.font = (__bridge CFTypeRef)
                    [UIFont systemFontOfSize:8.0 weight:UIFontWeightMedium];
                code.foregroundColor =
                    [UIColor colorWithWhite:0.75 alpha:1.0].CGColor;
                code.hidden = YES;
                [g_hostedLayer addSublayer:code];
                g_hostedLQSummonerCodeLabels[i][k] = code;
            }

            UIImageView *hero = [[UIImageView alloc]
                initWithFrame:CGRectMake(0, 0, kDSLQHeroIconSize,
                                         kDSLQHeroIconSize)];
            hero.contentMode = UIViewContentModeScaleAspectFill;
            hero.clipsToBounds = YES;
            hero.layer.cornerRadius = kDSLQHeroIconSize * 0.5;
            hero.layer.masksToBounds = YES;
            hero.layer.borderWidth = 2.0;
            hero.layer.borderColor =
                [UIColor colorWithRed:1.0 green:0.10 blue:0.12 alpha:1.0].CGColor;
            hero.layer.contentsScale = scale;
            hero.hidden = YES;
            hero.userInteractionEnabled = NO;
            hero.layer.actions = noAnim;
            [g_hostedESPView addSubview:hero];
            g_hostedLQHeroViews[i] = hero;

            UIImageView *statusHero = [[UIImageView alloc]
                initWithFrame:CGRectZero];
            statusHero.contentMode = UIViewContentModeScaleAspectFill;
            statusHero.clipsToBounds = YES;
            statusHero.layer.masksToBounds = YES;
            statusHero.layer.borderWidth = 1.2;
            statusHero.layer.borderColor =
                [UIColor colorWithRed:0.86 green:0.15 blue:0.15 alpha:1.0].CGColor;
            statusHero.layer.contentsScale = scale;
            statusHero.hidden = YES;
            statusHero.userInteractionEnabled = NO;
            statusHero.layer.actions = noAnim;
            [g_hostedESPView addSubview:statusHero];
            g_hostedLQStatusHeroViews[i] = statusHero;

            CALayer *statusDim = [CALayer layer];
            statusDim.actions = noAnim;
            statusDim.contentsScale = scale;
            statusDim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
            statusDim.hidden = YES;
            [statusHero.layer addSublayer:statusDim];
            g_hostedLQStatusDimOverlays[i] = statusDim;

            CATextLayer *statusRevive = [CATextLayer layer];
            statusRevive.actions = noAnim;
            statusRevive.contentsScale = scale;
            statusRevive.alignmentMode = kCAAlignmentCenter;
            statusRevive.fontSize = 12.0;
            statusRevive.font = (__bridge CFTypeRef)
                [UIFont systemFontOfSize:12.0 weight:UIFontWeightHeavy];
            statusRevive.foregroundColor =
                [UIColor colorWithRed:1.0 green:0.16 blue:0.16 alpha:1.0].CGColor;
            statusRevive.shadowColor = UIColor.blackColor.CGColor;
            statusRevive.shadowOpacity = 0.9;
            statusRevive.shadowRadius = 1.0;
            statusRevive.shadowOffset = CGSizeZero;
            statusRevive.zPosition = 7.0;
            statusRevive.hidden = YES;
            [g_hostedLayer addSublayer:statusRevive];
            g_hostedLQStatusReviveLabels[i] = statusRevive;

            CALayer *statusHpBg = [CALayer layer];
            statusHpBg.actions = noAnim;
            statusHpBg.contentsScale = scale;
            statusHpBg.cornerRadius = 0.0;
            statusHpBg.masksToBounds = YES;
            statusHpBg.backgroundColor =
                [UIColor colorWithRed:0.06 green:0.08 blue:0.12 alpha:0.90].CGColor;
            statusHpBg.borderWidth = 0.5;
            statusHpBg.borderColor = [UIColor colorWithWhite:0.0 alpha:0.90].CGColor;
            statusHpBg.zPosition = 5.0;
            statusHpBg.hidden = YES;
            [g_hostedLayer addSublayer:statusHpBg];
            g_hostedLQStatusHpBg[i] = statusHpBg;

            CALayer *statusHpFill = [CALayer layer];
            statusHpFill.actions = noAnim;
            statusHpFill.contentsScale = scale;
            statusHpFill.cornerRadius = 0.0;
            statusHpFill.backgroundColor =
                [UIColor colorWithRed:0.15 green:0.54 blue:0.96 alpha:1.0].CGColor;
            statusHpFill.hidden = YES;
            [statusHpBg addSublayer:statusHpFill];
            g_hostedLQStatusHpFill[i] = statusHpFill;

            CAShapeLayer *ultimateDiamond = [CAShapeLayer layer];
            ultimateDiamond.actions = noAnim;
            ultimateDiamond.contentsScale = scale;
            ultimateDiamond.zPosition = 6.0;
            ultimateDiamond.hidden = YES;
            [g_hostedLayer addSublayer:ultimateDiamond];
            g_hostedLQUltimateDiamonds[i] = ultimateDiamond;

            CATextLayer *ultimateLabel = [CATextLayer layer];
            ultimateLabel.actions = noAnim;
            ultimateLabel.contentsScale = scale;
            ultimateLabel.alignmentMode = kCAAlignmentCenter;
            ultimateLabel.fontSize = 8.5;
            ultimateLabel.font = (__bridge CFTypeRef)
                [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold];
            ultimateLabel.foregroundColor = UIColor.whiteColor.CGColor;
            ultimateLabel.zPosition = 7.0;
            ultimateLabel.hidden = YES;
            [g_hostedLayer addSublayer:ultimateLabel];
            g_hostedLQUltimateLabels[i] = ultimateLabel;

            CATextLayer *talentLabel = [CATextLayer layer];
            talentLabel.actions = noAnim;
            talentLabel.contentsScale = scale;
            talentLabel.alignmentMode = kCAAlignmentCenter;
            talentLabel.fontSize = 10.0;
            talentLabel.font = (__bridge CFTypeRef)
                [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
            talentLabel.foregroundColor = UIColor.whiteColor.CGColor;
            talentLabel.backgroundColor =
                [UIColor colorWithWhite:0 alpha:0.72].CGColor;
            talentLabel.cornerRadius = 7.0;
            talentLabel.hidden = YES;
            [g_hostedLayer addSublayer:talentLabel];
            g_hostedLQTalentLabels[i] = talentLabel;
        }

        for (int i = 0; i < kDSLQMaxMonsters; i++) {
            CALayer *worldDot = [CALayer layer];
            worldDot.actions = noAnim;
            worldDot.contentsScale = scale;
            worldDot.backgroundColor = UIColor.redColor.CGColor;
            worldDot.hidden = YES;
            [g_hostedLayer addSublayer:worldDot];
            g_hostedLQMonsterViews[i] = worldDot;

            CATextLayer *worldHp = [CATextLayer layer];
            worldHp.actions = noAnim;
            worldHp.contentsScale = scale;
            worldHp.alignmentMode = kCAAlignmentCenter;
            worldHp.fontSize = 12.0;
            worldHp.font = (__bridge CFTypeRef)
                [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
            worldHp.foregroundColor = UIColor.redColor.CGColor;
            worldHp.hidden = YES;
            [g_hostedLayer addSublayer:worldHp];
            g_hostedLQMonsterHealthLabels[i] = worldHp;

            CALayer *mapDot = [CALayer layer];
            mapDot.actions = noAnim;
            mapDot.contentsScale = scale;
            mapDot.backgroundColor = UIColor.redColor.CGColor;
            mapDot.hidden = YES;
            [g_hostedLayer addSublayer:mapDot];
            g_hostedLQMonsterMinimapViews[i] = mapDot;
        }

        ds_hosted_lq_reset_slots(YES);
    }

    g_hostedLayerReady.store(true, std::memory_order_release);
    ds_hosted_overlay_start_display_link();
    g_hostedContextId = contextId;
    g_hostedLastOrientation = 0;  // force the first transform update
    return contextId;
}

static void ds_hosted_overlay_frame(void) {
    ds_hosted_menu_ensure();
    if (!g_hostedLayerReady.load(std::memory_order_acquire)) {
        CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
        if (now - g_hostedLastSetupTryAt >= 2.0) {
            g_hostedLastSetupTryAt = now;
            dispatch_async(dispatch_get_main_queue(), ^{
                unsigned contextId = ds_hosted_overlay_setup_on_main();
                if (contextId) {
                    dispatch_async(ds_bridge_queue(), ^{
                        ds_hosted_overlay_register(contextId);
                    });
                }
            });
        }
        return;
    }

    DSHostedRenderSnapshot snapshot = {};

    // FBSOrientationObserver follows the actual foreground application. While
    // Home is portrait, stop touching the suspended game's mapped pages; the
    // same reader state resumes when its landscape scene becomes active again.
    UIInterfaceOrientation activeOrientation = ds_active_orientation();
    if (UIInterfaceOrientationIsPortrait(activeOrientation)) {
        ds_hosted_publish_render_snapshot(snapshot);
        return;
    }

    ds_lq_tick();
    snapshot.lqRenderSourceReady = ds_lq_has_render_source();

    g_hostedPushedFrames++;
    ds_hosted_publish_render_snapshot(snapshot);
}

static void ds_hosted_overlay_start(void) {
    if (g_hostedTimer) return;
    g_hostedLastSetupTryAt = 0;
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    ds_lq_overlay_reset();
    ds_lq_prewarm_all_hero_images();
    dispatch_async(dispatch_get_main_queue(), ^{
        if (g_hostedWindow) g_hostedWindow.hidden = NO;
        unsigned contextId = ds_hosted_overlay_setup_on_main();
        unsigned menuContextId = ds_hosted_menu_setup_on_main();
        if (contextId || menuContextId) {
            dispatch_async(ds_bridge_queue(), ^{
                if (contextId) ds_hosted_overlay_register(contextId);
                if (menuContextId) ds_hosted_menu_register(menuContextId);
                if (g_hostedTimer) {
                    uint32_t maximumFrameRate = MAX(
                        g_hostedMaximumFrameRate.load(std::memory_order_acquire),
                        30u);
                    dispatch_source_set_timer(
                        g_hostedTimer, DISPATCH_TIME_NOW,
                        (uint64_t)(NSEC_PER_SEC / maximumFrameRate),
                        1 * NSEC_PER_MSEC);
                }
            });
        }
    });
    g_hostedTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                           ds_bridge_queue());
    uint32_t maximumFrameRate = MAX(
        g_hostedMaximumFrameRate.load(std::memory_order_acquire), 30u);
    dispatch_source_set_timer(g_hostedTimer, DISPATCH_TIME_NOW,
                              (uint64_t)(NSEC_PER_SEC / maximumFrameRate),
                              1 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(g_hostedTimer, ^{
        if (g_hostedLayerReady.load(std::memory_order_acquire)) {
            uint64_t pulse = g_hostedDisplayPulse.load(std::memory_order_acquire);
            if (pulse == g_hostedConsumedDisplayPulse) return;
            g_hostedConsumedDisplayPulse = pulse;
        }
        ds_hosted_overlay_frame();
    });
    dispatch_resume(g_hostedTimer);
}

// Pause rendering without dropping the local window/CAContext or the
// SpringBoard-side registration: the next enable is then fully local
// (one-shot channel design). Every ESP layer is hidden so the hosted window
// commits one transparent frame before the display link stops.
static void ds_hosted_overlay_pause(void) {
    if (g_hostedTimer) {
        dispatch_source_cancel(g_hostedTimer);
        g_hostedTimer = nil;
    }
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedSnapshots[0] = {};
    g_hostedSnapshots[1] = {};
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    ds_lq_overlay_reset();
    dispatch_async(dispatch_get_main_queue(), ^{
        [g_hostedDisplayLink invalidate];
        g_hostedDisplayLink = nil;
        g_hostedDisplayLinkDriver = nil;
        ds_hosted_menu_set_expanded(NO);
        g_hostedMenuWindow.hidden = YES;
        if (g_hostedWindow) g_hostedWindow.hidden = YES;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        ds_hosted_lq_reset_slots(YES);
        [CATransaction commit];
    });
}

static void ds_hosted_overlay_stop(void) {
    if (g_hostedTimer) {
        dispatch_source_cancel(g_hostedTimer);
        g_hostedTimer = nil;
    }
    g_hostedRemoteController = 0;
    g_hostedMenuRemoteController = 0;
    g_hostedMenuLastSetupTryAt = 0;
    g_hostedMenuLastRegisterTryAt = 0;
    g_hostedMenuLastOrientation = 0;
    g_hostedSBPid = 0;
    g_hostedLayerReady.store(false, std::memory_order_release);
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedSnapshots[0] = {};
    g_hostedSnapshots[1] = {};
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    ds_lq_overlay_reset();
    dispatch_async(dispatch_get_main_queue(), ^{
        [g_hostedDisplayLink invalidate];
        g_hostedDisplayLink = nil;
        g_hostedDisplayLinkDriver = nil;
        g_hostedWindow.hidden = YES;
        g_hostedWindow = nil;   // drops the window + its hosted context
        g_hostedESPView = nil;
        g_hostedLayer = nil;
        g_hostedMenuWindow.hidden = YES;
        g_hostedMenuWindow = nil;
        g_hostedMenuViewController = nil;
        g_hostedMenuContextId = 0;
        g_hostedMenuExpanded = NO;
        g_hostedPortraitNotchHeight = 0.0;
        ds_hosted_lq_reset_slots(YES);
        for (int index = 0; index < kDSLQMaxEnemies; index++) {
            g_hostedLQHeroViews[index] = nil;
            g_hostedLQMinimapViews[index] = nil;
            g_hostedLQStatusHeroViews[index] = nil;
            g_hostedLQStatusDimOverlays[index] = nil;
            g_hostedLQStatusReviveLabels[index] = nil;
            g_hostedLQStatusHpBg[index] = nil;
            g_hostedLQStatusHpFill[index] = nil;
            g_hostedLQStatusMaxHp[index] = 0;
            g_hostedLQHealthLabels[index] = nil;
            for (int k = 0; k < 3; k++) {
                g_hostedLQSkillIcons[index][k] = nil;
                g_hostedLQSkillDimOverlays[index][k] = nil;
                g_hostedLQSkillLabels[index][k] = nil;
            }
            for (int k = 0; k < 2; k++) {
                g_hostedLQSummonerLabels[index][k] = nil;
                g_hostedLQSummonerIcons[index][k] = nil;
                g_hostedLQSummonerDimOverlays[index][k] = nil;
                g_hostedLQSummonerCodeLabels[index][k] = nil;
            }
            g_hostedLQUltimateDiamonds[index] = nil;
            g_hostedLQUltimateLabels[index] = nil;
            g_hostedLQTalentLabels[index] = nil;
        }
        for (int index = 0; index < kDSLQMaxMonsters; index++) {
            g_hostedLQMonsterViews[index] = nil;
            g_hostedLQMonsterHealthLabels[index] = nil;
            g_hostedLQMonsterMinimapViews[index] = nil;
        }
        g_hostedContentBounds = CGRectNull;
    });
}
