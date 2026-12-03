-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMMODE

create procedure [sp_MSupd_dboIAXMMODE]
  @c1 varchar(4) = NULL,
  @c2 varchar(30) = NULL,
  @c3 numeric(2,0) = NULL,
  @c4 numeric(2,0) = NULL,
  @c5 numeric(2,0) = NULL,
  @c6 numeric(2,0) = NULL,
  @c7 varchar(10) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(5) = NULL,
  @c10 varchar(2000) = NULL,
  @c11 varchar(2000) = NULL,
  @pkc1 varchar(4) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMMODE] set
  [IACOD_MODE] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IACOD_MODE] end,
  [IADES_MODE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IADES_MODE] end,
  [INNUM_PART] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [INNUM_PART] end,
  [INNUM_INSTL] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [INNUM_INSTL] end,
  [INNUM_2ND_INSTL_OFFSET] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [INNUM_2ND_INSTL_OFFSET] end,
  [INNUM_SUB_INSTL_OFFSET] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [INNUM_SUB_INSTL_OFFSET] end,
  [ZS_SDAV] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [PROD_LIST] end   where [IACOD_MODE] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_MODE] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMODE]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMMODE] set
  [IADES_MODE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IADES_MODE] end,
  [INNUM_PART] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [INNUM_PART] end,
  [INNUM_INSTL] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [INNUM_INSTL] end,
  [INNUM_2ND_INSTL_OFFSET] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [INNUM_2ND_INSTL_OFFSET] end,
  [INNUM_SUB_INSTL_OFFSET] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [INNUM_SUB_INSTL_OFFSET] end,
  [ZS_SDAV] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [PROD_LIST] end   where [IACOD_MODE] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_MODE] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMODE]', @param2=@primarykey_text   End
end 
end 
