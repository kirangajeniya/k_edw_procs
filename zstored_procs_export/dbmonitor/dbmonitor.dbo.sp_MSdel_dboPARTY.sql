-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboPARTY

create procedure [sp_MSdel_dboPARTY]
  @pkc1 varchar(12)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[PARTY]    where [PARTYID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY]', @param2=@primarykey_text    End
end  
