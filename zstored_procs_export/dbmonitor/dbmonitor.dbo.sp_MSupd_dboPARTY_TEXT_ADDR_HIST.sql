-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_TEXT_ADDR_HIST

create procedure [sp_MSupd_dboPARTY_TEXT_ADDR_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(2) = NULL,
  @c4 char(1) = NULL,
  @c5 varchar(255) = NULL,
  @c6 varchar(255) = NULL,
  @c7 varchar(255) = NULL,
  @c8 varchar(255) = NULL,
  @c9 varchar(100) = NULL,
  @c10 varchar(4) = NULL,
  @c11 varchar(4) = NULL,
  @c12 varchar(25) = NULL,
  @c13 varchar(40) = NULL,
  @c14 varchar(40) = NULL,
  @c15 varchar(25) = NULL,
  @c16 varchar(25) = NULL,
  @c17 varchar(40) = NULL,
  @c18 varchar(255) = NULL,
  @c19 varchar(25) = NULL,
  @c20 varchar(255) = NULL,
  @c21 varchar(10) = NULL,
  @c22 varchar(50) = NULL,
  @c23 datetime2(0) = NULL,
  @c24 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[PARTY_TEXT_ADDR_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PURPOSE] end,
  [ACTIVE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ACTIVE] end,
  [LINE1] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LINE1] end,
  [LINE3] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [LINE3] end,
  [LINE2] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [LINE2] end,
  [LINE4] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [LINE4] end,
  [EMAIL] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [EMAIL] end,
  [APT_NO] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [APT_NO] end,
  [FLOOR] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [FLOOR] end,
  [BLOCK] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [BLOCK] end,
  [ST_NAME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ST_NAME] end,
  [ST_NUMBER] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ST_NUMBER] end,
  [CITY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [CITY] end,
  [COUNTRY] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [COUNTRY] end,
  [DISTRICT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [DISTRICT] end,
  [DOC_LOC] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [DOC_LOC] end,
  [GEO_CODE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [GEO_CODE] end,
  [MATCH_CODE] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MATCH_CODE] end,
  [STATE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [STATE] end,
  [ZIP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ZIP] end,
  [AV_FROM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [AV_FROM] end,
  [AV_TO] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [AV_TO] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_TEXT_ADDR_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_TEXT_ADDR_HIST] set
  [ACTIVE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ACTIVE] end,
  [LINE1] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LINE1] end,
  [LINE3] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [LINE3] end,
  [LINE2] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [LINE2] end,
  [LINE4] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [LINE4] end,
  [EMAIL] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [EMAIL] end,
  [APT_NO] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [APT_NO] end,
  [FLOOR] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [FLOOR] end,
  [BLOCK] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [BLOCK] end,
  [ST_NAME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ST_NAME] end,
  [ST_NUMBER] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ST_NUMBER] end,
  [CITY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [CITY] end,
  [COUNTRY] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [COUNTRY] end,
  [DISTRICT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [DISTRICT] end,
  [DOC_LOC] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [DOC_LOC] end,
  [GEO_CODE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [GEO_CODE] end,
  [MATCH_CODE] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MATCH_CODE] end,
  [STATE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [STATE] end,
  [ZIP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ZIP] end,
  [AV_FROM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [AV_FROM] end,
  [AV_TO] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [AV_TO] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_TEXT_ADDR_HIST]', @param2=@primarykey_text   End
end 
end 
