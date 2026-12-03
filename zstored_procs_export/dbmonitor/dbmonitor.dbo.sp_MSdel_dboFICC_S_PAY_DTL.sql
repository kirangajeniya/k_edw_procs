-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFICC_S_PAY_DTL

create procedure [sp_MSdel_dboFICC_S_PAY_DTL]
  @pkc1 varchar(16),
  @pkc2 varchar(20),
  @pkc3 varchar(12),
  @pkc4 varchar(8)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FICC_S_PAY_DTL]    where [CLAIMNO] = @pkc1
  and [PAYEE_TYPE] = @pkc2
  and [PAYEE_CODE] = @pkc3
  and [CLAIM_CODE] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_TYPE] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_CODE] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[CLAIM_CODE] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_PAY_DTL]', @param2=@primarykey_text    End
end  
