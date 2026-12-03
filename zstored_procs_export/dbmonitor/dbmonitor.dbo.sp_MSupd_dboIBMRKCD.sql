-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIBMRKCD

create procedure [sp_MSupd_dboIBMRKCD]
  @c1 varchar(30) = NULL,
  @c2 varchar(1) = NULL,
  @c3 varchar(4) = NULL,
  @c4 varchar(256) = NULL,
  @c5 varchar(256) = NULL,
  @c6 varchar(256) = NULL,
  @c7 varchar(256) = NULL,
  @c8 varchar(3) = NULL,
  @c9 numeric(6,0) = NULL,
  @c10 varchar(12) = NULL,
  @c11 varchar(30) = NULL,
  @c12 varchar(30) = NULL,
  @c13 numeric(6,0) = NULL,
  @c14 numeric(17,2) = NULL,
  @c15 numeric(17,2) = NULL,
  @c16 varchar(30) = NULL,
  @c17 varchar(30) = NULL,
  @c18 varchar(30) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(18) = NULL,
  @c21 numeric(5,2) = NULL,
  @c22 varchar(1) = NULL,
  @c23 varchar(18) = NULL,
  @c24 varchar(1) = NULL,
  @c25 varchar(18) = NULL,
  @c26 varchar(1) = NULL,
  @c27 varchar(18) = NULL,
  @c28 varchar(10) = NULL,
  @c29 varchar(1) = NULL,
  @c30 varchar(5) = NULL,
  @c31 varchar(2000) = NULL,
  @c32 varchar(2000) = NULL,
  @c33 varchar(256) = NULL,
  @pkc1 varchar(30) = NULL,
  @pkc2 varchar(1) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[IBMRKCD] set
  [IACOD_RSK] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IACOD_RSK] end,
  [IATYP_RSK_BLK] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IATYP_RSK_BLK] end,
  [IACAT_RSK] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IACAT_RSK] end,
  [IADES_RSK1] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IADES_RSK1] end,
  [IADES_RSK2] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IADES_RSK2] end,
  [IADES_RSK3] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IADES_RSK3] end,
  [IADES_RSK4] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IADES_RSK4] end,
  [INNOS_LIMIT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [INNOS_LIMIT] end,
  [INDTE_LAST_INSP] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [INDTE_LAST_INSP] end,
  [IANAM_INSP_BY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IANAM_INSP_BY] end,
  [IADES_INSP_REMKS1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IADES_INSP_REMKS1] end,
  [IADES_INSP_REMKS2] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IADES_INSP_REMKS2] end,
  [INDTE_NEXT_INSP] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [INDTE_NEXT_INSP] end,
  [INAMT_NET_RETN] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [INAMT_NET_RETN] end,
  [INAMT_LARGEST_CLAIM_FGU] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [INAMT_LARGEST_CLAIM_FGU] end,
  [IADES_CLAIM_NARR1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IADES_CLAIM_NARR1] end,
  [IADES_CLAIM_NARR2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IADES_CLAIM_NARR2] end,
  [IADES_CLAIM_NARR3] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IADES_CLAIM_NARR3] end,
  [IACOD_LEVEL1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IACOD_LEVEL1] end,
  [IACOD_PARENT_BLK1] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IACOD_PARENT_BLK1] end,
  [INPER_EML] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [INPER_EML] end,
  [IACOD_LEVEL2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IACOD_LEVEL2] end,
  [IACOD_PARENT_BLK2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IACOD_PARENT_BLK2] end,
  [IACOD_LEVEL3] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IACOD_LEVEL3] end,
  [IACOD_PARENT_BLK3] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IACOD_PARENT_BLK3] end,
  [IACOD_LEVEL4] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IACOD_LEVEL4] end,
  [IACOD_PARENT_BLK4] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IACOD_PARENT_BLK4] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PROD_LIST] end,
  [IADES_RSK_ALT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IADES_RSK_ALT] end   where [IACOD_RSK] = @pkc1
  and [IATYP_RSK_BLK] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_RSK] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IATYP_RSK_BLK] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IBMRKCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IBMRKCD] set
  [IACAT_RSK] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IACAT_RSK] end,
  [IADES_RSK1] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IADES_RSK1] end,
  [IADES_RSK2] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IADES_RSK2] end,
  [IADES_RSK3] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IADES_RSK3] end,
  [IADES_RSK4] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IADES_RSK4] end,
  [INNOS_LIMIT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [INNOS_LIMIT] end,
  [INDTE_LAST_INSP] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [INDTE_LAST_INSP] end,
  [IANAM_INSP_BY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IANAM_INSP_BY] end,
  [IADES_INSP_REMKS1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IADES_INSP_REMKS1] end,
  [IADES_INSP_REMKS2] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IADES_INSP_REMKS2] end,
  [INDTE_NEXT_INSP] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [INDTE_NEXT_INSP] end,
  [INAMT_NET_RETN] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [INAMT_NET_RETN] end,
  [INAMT_LARGEST_CLAIM_FGU] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [INAMT_LARGEST_CLAIM_FGU] end,
  [IADES_CLAIM_NARR1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IADES_CLAIM_NARR1] end,
  [IADES_CLAIM_NARR2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IADES_CLAIM_NARR2] end,
  [IADES_CLAIM_NARR3] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IADES_CLAIM_NARR3] end,
  [IACOD_LEVEL1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IACOD_LEVEL1] end,
  [IACOD_PARENT_BLK1] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IACOD_PARENT_BLK1] end,
  [INPER_EML] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [INPER_EML] end,
  [IACOD_LEVEL2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IACOD_LEVEL2] end,
  [IACOD_PARENT_BLK2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IACOD_PARENT_BLK2] end,
  [IACOD_LEVEL3] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IACOD_LEVEL3] end,
  [IACOD_PARENT_BLK3] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IACOD_PARENT_BLK3] end,
  [IACOD_LEVEL4] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IACOD_LEVEL4] end,
  [IACOD_PARENT_BLK4] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IACOD_PARENT_BLK4] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PROD_LIST] end,
  [IADES_RSK_ALT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IADES_RSK_ALT] end   where [IACOD_RSK] = @pkc1
  and [IATYP_RSK_BLK] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_RSK] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IATYP_RSK_BLK] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IBMRKCD]', @param2=@primarykey_text   End
end 
end 
