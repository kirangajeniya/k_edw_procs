-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFICC_M_CMOVT

create procedure [sp_MSdel_dboFICC_M_CMOVT]
  @pkc1 varchar(16),
  @pkc2 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FICC_M_CMOVT]    where [CLAIMNO] = @pkc1
  and [MVMTNO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CMOVT]', @param2=@primarykey_text    End
end  
