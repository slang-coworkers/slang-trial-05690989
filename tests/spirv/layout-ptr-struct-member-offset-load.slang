// Reading a std430 struct through a `LayoutPtr` into a local value must read the member
// that follows a nested struct at its std430 offset (32), not at the end of the nested
// struct's fields (28). The stride of the same struct in a structured buffer is 40, also
// when debug info for it is emitted.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -vk -output-using-type -emit-spirv-directly
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -vk -output-using-type -emit-spirv-directly -xslang -g2

struct Inner
{
    uint a;
    uint b;
    uint64_t ptr; // Makes the alignment of `Inner` 8.
    int c;
    int d;
    int e;
};

struct Parent
{
    Inner inner;
    uint after;
};

// Word i holds the value i, so a value read from the buffer gives its byte offset / 4.
//TEST_INPUT: set ptr = ubuffer(data=[0 1 2 3 4 5 6 7 8 9 10 11], stride=4)
uniform LayoutPtr<Parent, Std430DataLayout> ptr;

//TEST_INPUT: set sb = ubuffer(data=[0 1 2 3 4 5 6 7 8 9], stride=40)
RWStructuredBuffer<Parent> sb;

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0], stride=4)
RWStructuredBuffer<uint> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Parent k = *ptr;
    // CHECK: 6
    outputBuffer[0] = uint(k.inner.e);
    // CHECK-NEXT: 8
    outputBuffer[1] = k.after;
    // CHECK-NEXT: 8
    outputBuffer[2] = ptr.after;

    uint count, stride;
    sb.GetDimensions(count, stride);
    // CHECK-NEXT: 40
    outputBuffer[3] = stride;
    // CHECK-NEXT: 8
    outputBuffer[4] = sb[0].after;
}
