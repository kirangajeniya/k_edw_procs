-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIBMRKCD

create procedure [sp_MSdel_dboIBMRKCD]
  @pkc1 varchar(30),
  @pkc2 varchar(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IBMRKCD]    where [IACOD_RSK] = @pkc1
  and [IATYP_RSK_BLK] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_RSK] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IATYP_RSK_BLK] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IBMRKCD]', @param2=@primarykey_text    End
end  
