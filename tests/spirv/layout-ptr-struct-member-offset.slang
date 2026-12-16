// The member offsets of a std430 struct reached through a `LayoutPtr` must not depend on
// other layout queries made on the lowered type during SPIR-V emission. Loading the
// whole struct (which computes the `Aligned` operand) and emitting debug info for it
// (`-g2`) both query a layout, and the natural layout does not pad `Inner` to 32 bytes.

//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm -entry loadWholeStruct -stage compute
//TEST:SIMPLE(filecheck=CHECK,DEBUG): -target spirv-asm -entry accessFields -stage compute -g2

// CHECK-DAG: OpMemberDecorate %Inner_std430 5 Offset 24
// CHECK-DAG: OpMemberDecorate %Parent_std430 1 Offset 32
// CHECK-DAG: OpDecorate %_ptr_PhysicalStorageBuffer_Parent_std430 ArrayStride 40

// The debug info of the std430 struct gives the same layout, in bits.
// DEBUG-DAG: [[AFTER:%[0-9]+]] = OpString "after"
// DEBUG-DAG: [[PARENT:%[0-9]+]] = OpString "Parent_std430"
// DEBUG-DAG: DebugTypeMember [[AFTER]] {{%[0-9]+}} {{%[0-9]+}} {{%uint_[0-9]+}} {{%uint_[0-9]+}} %uint_256 %uint_32
// DEBUG-DAG: DebugTypeComposite [[PARENT]] %uint_1 {{%[0-9]+}} {{%uint_[0-9]+}} {{%uint_[0-9]+}} {{%[0-9]+}} [[PARENT]] %uint_288

struct Inner
{
    uint a;
    uint b;
    uint64_t ptr; // Makes the alignment of `Inner` 8.
    int c;
    int d;
    int e;
    // The size is 28, so the std430 stride of `Inner` is 32.
};

struct Parent
{
    Inner inner;
    uint after;
};

struct PushConstants
{
    uint64_t params;
};

[numthreads(1, 1, 1)]
void loadWholeStruct(uniform PushConstants pc)
{
    Parent k = *reinterpret<LayoutPtr<Parent, Std430DataLayout>>(pc.params);
    reinterpret<LayoutPtr<Parent, Std430DataLayout>>(pc.params).after = uint(k.inner.e) + 1u;
}

[numthreads(1, 1, 1)]
void accessFields(uniform PushConstants pc)
{
    let ref = reinterpret<LayoutPtr<Parent, Std430DataLayout>>(pc.params);
    ref.after = uint(ref.inner.e) + 1u;
}
