-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboPARTY_CORP_CUST_HIST

create procedure [sp_MSdel_dboPARTY_CORP_CUST_HIST]
  @pkc1 varchar(12),
  @pkc2 numeric(4,0)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[PARTY_CORP_CUST_HIST]    where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_CORP_CUST_HIST]', @param2=@primarykey_text    End
end  
