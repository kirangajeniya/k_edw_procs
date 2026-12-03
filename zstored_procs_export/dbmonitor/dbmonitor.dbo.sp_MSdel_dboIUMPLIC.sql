-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMPLIC

create procedure [sp_MSdel_dboIUMPLIC]
  @pkc1 varchar(8),
  @pkc2 varchar(2),
  @pkc3 varchar(6),
  @pkc4 varchar(16),
  @pkc5 varchar(3),
  @pkc6 varchar(5),
  @pkc7 varchar(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMPLIC]    where [IACOD_ACC_CD] = @pkc1
  and [IACOD_INST_NO] = @pkc2
  and [IACOD_COVG_CD] = @pkc3
  and [IUWP2_POL_NO] = @pkc4
  and [IUWP2_POL_ENDT_NO] = @pkc5
  and [IUWP2_ITEM_NO] = @pkc6
  and [IUWP2_SECT_NO] = @pkc7
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_ACC_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_INST_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc5,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc6,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc7,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIC]', @param2=@primarykey_text    End
end  
