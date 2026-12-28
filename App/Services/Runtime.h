#include <onnxruntime/onnxruntime_c_api.h>

#include <mach/mach.h>
// How much memory the app holds, as iOS counts it. In C, because Swift 6 won't touch mach_task_self_.
static inline long heldMegabytes(void) {
    task_vm_info_data_t i; mach_msg_type_number_t n = TASK_VM_INFO_COUNT;
    return task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&i, &n) == KERN_SUCCESS ? (long)(i.phys_footprint >> 20) : -1;
}
