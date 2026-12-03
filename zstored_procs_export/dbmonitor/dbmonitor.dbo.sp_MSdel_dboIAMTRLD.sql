-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAMTRLD

create procedure [sp_MSdel_dboIAMTRLD]
  @pkc1 varchar(10),
  @pkc2 varchar(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAMTRLD]    where [IAMRD_ACT_NO] = @pkc1
  and [IAMRD_SEQ] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRD_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAMRD_SEQ] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLD]', @param2=@primarykey_text    End
end  
