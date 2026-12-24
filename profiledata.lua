-- Read the data syntax written by Ashita settings and VanaCrossBar bindings.
-- Never execute another character's Lua files, including during preview.
local escapes={a='\a',b='\b',f='\f',n='\n',r='\r',t='\t',v='\v',
    ['\\']='\\',['"']='"',["'"]="'",['\n']='\n'}

local function read(text)
    local i=1
    local function skip()
        i=text:match('^%s*()',i)
    end
    local function take(token)
        skip()
        if text:sub(i,i+#token-1)==token then i=i+#token;return true end
    end
    local function expect(token)
        assert(take(token),'Expected '..token..' at byte '..i)
    end
    local function quoted(quote)
        local parts={}
        i=i+1
        while true do
            local stop=assert(text:find('['..quote..'\\\r\n]',i),'Unclosed string.')
            parts[#parts+1]=text:sub(i,stop-1)
            local c=text:sub(stop,stop)
            i=stop+1
            if c==quote then return table.concat(parts) end
            assert(c=='\\','Unescaped newline.')
            local digits=text:match('^%d%d?%d?',i)
            if digits then
                parts[#parts+1]=string.char(tonumber(digits))
                i=i+#digits
            else
                if text:sub(i,i+1)=='\r\n' then i=i+1 end
                parts[#parts+1]=assert(escapes[text:sub(i,i)],'Unsupported string escape.')
                i=i+1
            end
        end
    end
    local function key()
        skip()
        local c=text:sub(i,i)
        if c=='"' or c=="'" then return quoted(c) end
        local n=assert(text:match('^%d+',i),'Invalid table key.')
        i=i+#n
        return tonumber(n)
    end
    local function value(depth)
        assert(depth<24,'Profile nesting limit exceeded.')
        skip()
        local c=text:sub(i,i)
        if c=='"' or c=="'" then return quoted(c) end
        if take('false') then return false end
        if take('true') then return true end
        local number=text:match('^[-+%d.][%d.eE+-]*',i)
        if number then
            i=i+#number
            return assert(tonumber(number),'Invalid number.')
        end
        take('T')
        expect('{')
        local t,n={},0
        while not take('}') do
            local k,after=text:match('^([%a_][%w_]*)%s*=%s*()',i)
            if k then i=after
            elseif take('[') then k=key();expect(']');expect('=')
            else n=n+1;k=n end
            assert(t[k]==nil,'Duplicate field.')
            t[k]=value(depth+1)
            if not take(',') and not take(';') then expect('}');break end
        end
        return t
    end

    if take('require') then
        expect('(')
        assert(value(0)=='common','Unexpected settings dependency.')
        expect(')');take(';')
    end
    local result
    if take('local') then
        expect('settings');expect('=')
        result=value(0)
        take(';')
        while take('settings') do
            local group,k=result,nil
            while take('[') do
                if k then group=group[k] end
                k=key()
                expect(']')
            end
            expect('=')
            if k then group[k]=value(0) else result=value(0) end
            take(';')
        end
        expect('return');expect('settings')
    else
        expect('return')
        result=value(0)
    end
    take(';');skip()
    assert(i>#text and type(result)=='table','Unexpected profile content.')
    return result
end
return read
