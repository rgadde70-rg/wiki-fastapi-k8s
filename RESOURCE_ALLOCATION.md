# Resource Allocation Summary

## Part 1: Helm Chart Resource Requirements

This document verifies that the wiki-chart meets the assignment requirements of:
- Maximum 2 CPUs
- Maximum 4GB RAM  
- Maximum 5GB disk

---

## CPU Allocation

| Component   | CPU Limit | CPU Request |
|-------------|-----------|-------------|
| FastAPI     | 500m      | 250m        |
| PostgreSQL  | 500m      | 250m        |
| Prometheus  | 500m      | 250m        |
| Grafana     | 500m      | 250m        |
| **TOTAL**   | **2000m** | **1000m**   |

✅ **CPU Limit: 2000m (2.0 CPUs) - Within 2 CPU limit**

---

## Memory Allocation

| Component   | Memory Limit | Memory Request |
|-------------|--------------|----------------|
| FastAPI     | 512Mi        | 256Mi          |
| PostgreSQL  | 512Mi        | 256Mi          |
| Prometheus  | 1024Mi (1Gi) | 512Mi          |
| Grafana     | 512Mi        | 256Mi          |
| **TOTAL**   | **2560Mi**   | **1280Mi**     |

✅ **Memory Limit: 2560Mi (~2.5GB) - Within 4GB limit**

---

## Storage Allocation

| Component           | Storage Size |
|---------------------|--------------|
| PostgreSQL PVC      | 1Gi          |
| Prometheus PVC      | 2Gi          |
| Grafana PVC         | 1Gi          |
| **TOTAL**           | **4Gi**      |

✅ **Storage Total: 4GB - Within 5GB limit**

---

## Additional Overhead

### Container Image Sizes (Approximate)
- FastAPI (Python 3.13-slim based): ~150MB
- PostgreSQL 16-alpine: ~85MB
- Prometheus v2.48.0: ~240MB
- Grafana 10.2.2: ~320MB
- **Total Images: ~795MB**

### Kubernetes Overhead
- Pod metadata, configs, secrets: ~50MB
- **Total with overhead: ~850MB**

Combined with 4GB PVC storage:
- **Grand Total: ~4.85GB disk**

✅ **Total Disk Usage: ~4.85GB - Within 5GB limit**

---

## Resource Distribution Strategy

### CPU Distribution
- Each component gets 500m CPU limit (burst capacity)
- Each component gets 250m CPU request (guaranteed)
- Total burst: 2 CPUs
- Total guaranteed: 1 CPU

This allows:
- Efficient resource sharing
- Burst capacity when needed
- Prevents resource starvation

### Memory Distribution
- Prometheus gets more memory (1Gi) for time-series data
- Other components get 512Mi each
- Sufficient for typical workloads
- Prevents OOM kills

### Storage Distribution
- Prometheus gets 2Gi (stores metrics data)
- PostgreSQL gets 1Gi (application data)
- Grafana gets 1Gi (dashboards, user data)
- Appropriate for each component's needs

---

## Verification Commands

### Check Resource Limits in Cluster
```bash
# Check all pod resource limits
kubectl get pods -o custom-columns=NAME:.metadata.name,CPU_LIMIT:.spec.containers[*].resources.limits.cpu,MEM_LIMIT:.spec.containers[*].resources.limits.memory

# Check PVC sizes
kubectl get pvc -o custom-columns=NAME:.metadata.name,SIZE:.spec.resources.requests.storage,STATUS:.status.phase

# Calculate total CPU limits
kubectl get pods -o json | jq '[.items[].spec.containers[].resources.limits.cpu // "0" | gsub("m";"") | tonumber] | add'

# Calculate total memory limits (in Mi)
kubectl get pods -o json | jq '[.items[].spec.containers[].resources.limits.memory // "0" | gsub("Mi|Gi";"") | tonumber] | add'
```

### Verify with Helm
```bash
# Show computed values
helm get values wiki-release -a

# Check template rendering
helm template wiki-release ./wiki-chart | grep -A 5 "resources:"
```

---

## Compliance Summary

| Requirement | Limit | Actual | Status |
|-------------|-------|--------|--------|
| CPU         | 2.0   | 2.0    | ✅ PASS |
| RAM         | 4GB   | 2.5GB  | ✅ PASS |
| Disk        | 5GB   | 4.85GB | ✅ PASS |

**All requirements met successfully!** 🎉

---

## Notes

1. **CPU**: Exactly at the 2 CPU limit, efficiently distributed
2. **Memory**: Well under the 4GB limit with room for growth
3. **Storage**: Under the 5GB limit including all images and overhead
4. **Scalability**: Current allocation allows for optimization if needed

## Potential Optimizations (if needed)

If tighter resource constraints are required:

1. **Reduce Prometheus storage**: 2Gi → 1Gi (saves 1GB)
2. **Use smaller images**: Alpine-based images where possible
3. **Reduce retention**: Prometheus 7d → 3d retention
4. **Shared volume**: Could share PVC between Grafana/Prometheus (not recommended for production)

Current allocation is optimal for the assignment requirements.
