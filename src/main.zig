std :: @import("std");

pub PublicStruct :: struct {
    A :: 23;
    B :: 46;
};

pub main :: fn() void {
    std.log.info("Hello, World!", .{});

    typed_instance : PublicStruct = .{};
     _ = &typed_instance;

    std.log.info("{} + {} = {}", .{
        PublicStruct.A,
        PublicStruct.B,
        PublicStruct.A + PublicStruct.B,
    });

    counter : usize = 10;
    while(counter > 0){
        std.log.info("{}", .{counter});
        counter -= 1;
    }
}
