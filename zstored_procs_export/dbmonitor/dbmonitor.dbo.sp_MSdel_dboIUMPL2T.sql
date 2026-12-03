-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMPL2T

create procedure [sp_MSdel_dboIUMPL2T]
  @pkc1 varchar(16),
  @pkc3 varchar(5),
  @pkc4 varchar(2),
  @pkc2 varchar(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMPL2T]    where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_POL_ENDT_NO] = @pkc2
  and [IUWP2_ITEM_NO] = @pkc3
  and [IUWP2_SECT_NO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2T]', @param2=@primarykey_text    End
end  
