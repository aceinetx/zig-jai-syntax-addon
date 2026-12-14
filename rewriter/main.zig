const std = @import("std");

pub fn rewrite(allocator: std.mem.Allocator, code: [:0]const u8) !std.ArrayList(u8) {
    var rewritten_code: std.ArrayList(u8) = .empty;
    errdefer rewritten_code.deinit(allocator);

    try rewritten_code.appendSlice(allocator, code);

    var tokenizer: std.zig.Tokenizer = .{
        .buffer = code,
        .index = 0,
    };

    var offset: usize = 0;

    while (true) {
        const token = tokenizer.next();
        if (token.tag == .identifier) {
            const ident = token;
            const first_colon = tokenizer.next();
            var second_colon = tokenizer.next();
            var specifier: []const u8 = undefined;
            var is_type = false;

            if (first_colon.tag != .colon) {
                tokenizer.index = first_colon.loc.start;
                continue;
            }

            if (second_colon.tag == .colon) {
                specifier = "const ";
            } else if (second_colon.tag == .equal) {
                specifier = "var ";
            } else {
                // its prolly a type
                is_type = true;
                while (true) {
                    second_colon = tokenizer.next();
                    if (second_colon.tag == .colon) {
                        specifier = "const ";
                        break;
                    } else if (second_colon.tag == .equal) {
                        specifier = "var ";
                        break;
                    }
                }
            }

            // foo :: fn
            // fn foo

            const next_tok = tokenizer.next();
            if (next_tok.tag == .keyword_fn and second_colon.tag == .colon) {
                rewritten_code.items[first_colon.loc.start + offset] = ' ';
                rewritten_code.items[second_colon.loc.start + offset] = ' ';

                @memset(rewritten_code.items[ident.loc.start + offset .. ident.loc.end + offset], ' ');

                const name = code[ident.loc.start..ident.loc.end];
                const slice = try rewritten_code.addManyAt(allocator, next_tok.loc.end + offset, name.len + 1);
                slice[0] = ' ';
                @memcpy(slice[1..], name);

                offset += name.len + 1;
            } else {
                rewritten_code.items[first_colon.loc.start + offset] = '=';
                rewritten_code.items[second_colon.loc.start + offset] = ' ';
                if (is_type) {
                    rewritten_code.items[first_colon.loc.start + offset] = ':';
                    rewritten_code.items[second_colon.loc.start + offset] = '=';
                }

                const slice = try rewritten_code.addManyAt(allocator, ident.loc.start + offset, specifier.len);
                @memcpy(slice, specifier);

                offset += specifier.len;
            }
        }

        // tokenizer.dump(&token);
        if (token.tag == .eof) break;
    }

    return rewritten_code;
}

pub fn main(init: std.process.Init) !void {
    // const code =
    //     \\x : usize : 0;
    // ;
    // var rewritten_code = try rewrite(init.gpa, code);
    // defer rewritten_code.deinit(init.gpa);
    // std.debug.print("{s}\n", .{rewritten_code.items});

    const args = try init.minimal.args.toSlice(init.arena.allocator());

    const input = args[1];
    const output = args[2];

    const code = blk: {
        const file = try std.Io.Dir.cwd().openFile(init.io, input, .{});
        defer file.close(init.io);

        var buffer: [2048]u8 = undefined;
        var reader = file.reader(init.io, &buffer);
        const code = try reader.interface.allocRemaining(init.gpa, .unlimited);

        const sentinel_code = try init.gpa.printSentinel("{s}", .{code}, 0);
        init.gpa.free(code);

        break :blk sentinel_code;
    };
    defer init.gpa.free(code);

    var rewritten_code = try rewrite(init.gpa, code);
    defer rewritten_code.deinit(init.gpa);

    {
        const file = try std.Io.Dir.cwd().createFile(init.io, output, .{});
        defer file.close(init.io);

        try file.writeStreamingAll(init.io, rewritten_code.items);
    }
}
