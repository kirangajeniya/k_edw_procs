-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboPARTY_TEXT_ADDR_HIST

create procedure [sp_MSdel_dboPARTY_TEXT_ADDR_HIST]
  @pkc1 varchar(12),
  @pkc2 numeric(4,0),
  @pkc3 varchar(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[PARTY_TEXT_ADDR_HIST]    where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_TEXT_ADDR_HIST]', @param2=@primarykey_text    End
end  
