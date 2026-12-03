-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMPL3H

create procedure [sp_MSdel_dboIUMPL3H]
  @pkc1 varchar(16),
  @pkc2 varchar(5),
  @pkc3 varchar(2),
  @pkc4 varchar(6)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMPL3H]    where [IUWP3_POL_NO] = @pkc1
  and [IUWP3_ITEM_NO] = @pkc2
  and [IUWP3_SECT_NO] = @pkc3
  and [IUWP3_COVG_CD] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP3_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_ITEM_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_SECT_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_COVG_CD] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL3H]', @param2=@primarykey_text    End
end  
