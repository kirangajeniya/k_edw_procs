-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAMTRLH

create procedure [sp_MSdel_dboIAMTRLH]
  @pkc1 varchar(10)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAMTRLH]    where [IAMRH_ACT_NO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRH_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLH]', @param2=@primarykey_text    End
end  
