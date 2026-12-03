-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIDM_U_USER

create procedure [sp_MSupd_dboIDM_U_USER]
  @c1 varchar(40) = NULL,
  @c2 varchar(40) = NULL,
  @c3 varchar(40) = NULL,
  @c4 varchar(40) = NULL,
  @c5 varchar(40) = NULL,
  @c6 varchar(100) = NULL,
  @c7 varchar(40) = NULL,
  @c8 varchar(40) = NULL,
  @c9 varchar(40) = NULL,
  @c10 varchar(1) = NULL,
  @c11 varchar(40) = NULL,
  @c12 varchar(40) = NULL,
  @c13 varchar(2) = NULL,
  @c14 varchar(20) = NULL,
  @c15 varchar(80) = NULL,
  @c16 varchar(20) = NULL,
  @c17 numeric(2,0) = NULL,
  @c18 numeric(2,0) = NULL,
  @c19 datetime2(0) = NULL,
  @c20 varchar(max) = NULL,
  @c21 varchar(max) = NULL,
  @c22 varchar(2000) = NULL,
  @c23 varchar(5) = NULL,
  @c24 varchar(2000) = NULL,
  @c25 varchar(500) = NULL,
  @c26 varchar(500) = NULL,
  @c27 varchar(500) = NULL,
  @c28 varchar(500) = NULL,
  @c29 varchar(50) = NULL,
  @c30 float = NULL,
  @c31 varchar(40) = NULL,
  @c32 varchar(40) = NULL,
  @c33 varchar(40) = NULL,
  @c34 datetime2(0) = NULL,
  @c35 varchar(20) = NULL,
  @c36 varchar(40) = NULL,
  @c37 varchar(128) = NULL,
  @c38 datetime2(6) = NULL,
  @c39 varchar(100) = NULL,
  @c40 varchar(100) = NULL,
  @pkc1 varchar(40) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IDM_U_USER] set
  [USER_ID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [USER_ID] end,
  [USER_ADS_ID] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [USER_ADS_ID] end,
  [USER_PORTAL_ID] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [USER_PORTAL_ID] end,
  [USER_PARTY_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [USER_PARTY_ID] end,
  [USER_PARENT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [USER_PARENT] end,
  [USER_NAME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [USER_NAME] end,
  [USER_PASSWORD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [USER_PASSWORD] end,
  [USER_CREATOR_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [USER_CREATOR_ID] end,
  [USER_TYPE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [USER_TYPE] end,
  [USER_STATUS] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [USER_STATUS] end,
  [USER_AUTHGROUP] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [USER_AUTHGROUP] end,
  [USER_GROUP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [USER_GROUP] end,
  [USER_BRANCH] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [USER_BRANCH] end,
  [USER_LANG] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [USER_LANG] end,
  [USER_EMAIL] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [USER_EMAIL] end,
  [USER_MOBILE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [USER_MOBILE] end,
  [USER_RETRY_COUNT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [USER_RETRY_COUNT] end,
  [USER_MAX_RETRY_COUNT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [USER_MAX_RETRY_COUNT] end,
  [USER_EXPIRY_DATE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [USER_EXPIRY_DATE] end,
  [USER_PREFERENCES] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [USER_PREFERENCES] end,
  [USER_REMARKS] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [USER_REMARKS] end,
  [GRP_LIST] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [GRP_LIST] end,
  [HASALLOW] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [PROD_LIST] end,
  [RECOVERYQUESTION1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [RECOVERYQUESTION1] end,
  [RECOVERYQUESTION2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [RECOVERYQUESTION2] end,
  [RECOVERYANSWER1] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [RECOVERYANSWER1] end,
  [RECOVERYANSWER2] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RECOVERYANSWER2] end,
  [USER_NODE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [USER_NODE] end,
  [USER_AUTHORIZATION_LEVEL] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [USER_AUTHORIZATION_LEVEL] end,
  [USER_AGENCY_CODE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [USER_AGENCY_CODE] end,
  [USER_SUBAGENCY_CODE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [USER_SUBAGENCY_CODE] end,
  [USER_TECHNICAL] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [USER_TECHNICAL] end,
  [USER_VALID_FROM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [USER_VALID_FROM] end,
  [USER_PHONE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [USER_PHONE] end,
  [USER_OTHER_PARTY] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [USER_OTHER_PARTY] end,
  [PASSWORD_RECOVERY_STRING] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [PASSWORD_RECOVERY_STRING] end,
  [PASSWORD_RECOVERY_REQUEST_DATE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PASSWORD_RECOVERY_REQUEST_DATE] end,
  [PRINTER_ID] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PRINTER_ID] end,
  [USER_THEME] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [USER_THEME] end   where [USER_ID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[USER_ID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IDM_U_USER]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IDM_U_USER] set
  [USER_ADS_ID] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [USER_ADS_ID] end,
  [USER_PORTAL_ID] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [USER_PORTAL_ID] end,
  [USER_PARTY_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [USER_PARTY_ID] end,
  [USER_PARENT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [USER_PARENT] end,
  [USER_NAME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [USER_NAME] end,
  [USER_PASSWORD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [USER_PASSWORD] end,
  [USER_CREATOR_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [USER_CREATOR_ID] end,
  [USER_TYPE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [USER_TYPE] end,
  [USER_STATUS] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [USER_STATUS] end,
  [USER_AUTHGROUP] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [USER_AUTHGROUP] end,
  [USER_GROUP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [USER_GROUP] end,
  [USER_BRANCH] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [USER_BRANCH] end,
  [USER_LANG] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [USER_LANG] end,
  [USER_EMAIL] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [USER_EMAIL] end,
  [USER_MOBILE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [USER_MOBILE] end,
  [USER_RETRY_COUNT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [USER_RETRY_COUNT] end,
  [USER_MAX_RETRY_COUNT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [USER_MAX_RETRY_COUNT] end,
  [USER_EXPIRY_DATE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [USER_EXPIRY_DATE] end,
  [USER_PREFERENCES] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [USER_PREFERENCES] end,
  [USER_REMARKS] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [USER_REMARKS] end,
  [GRP_LIST] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [GRP_LIST] end,
  [HASALLOW] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [PROD_LIST] end,
  [RECOVERYQUESTION1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [RECOVERYQUESTION1] end,
  [RECOVERYQUESTION2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [RECOVERYQUESTION2] end,
  [RECOVERYANSWER1] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [RECOVERYANSWER1] end,
  [RECOVERYANSWER2] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RECOVERYANSWER2] end,
  [USER_NODE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [USER_NODE] end,
  [USER_AUTHORIZATION_LEVEL] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [USER_AUTHORIZATION_LEVEL] end,
  [USER_AGENCY_CODE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [USER_AGENCY_CODE] end,
  [USER_SUBAGENCY_CODE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [USER_SUBAGENCY_CODE] end,
  [USER_TECHNICAL] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [USER_TECHNICAL] end,
  [USER_VALID_FROM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [USER_VALID_FROM] end,
  [USER_PHONE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [USER_PHONE] end,
  [USER_OTHER_PARTY] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [USER_OTHER_PARTY] end,
  [PASSWORD_RECOVERY_STRING] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [PASSWORD_RECOVERY_STRING] end,
  [PASSWORD_RECOVERY_REQUEST_DATE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PASSWORD_RECOVERY_REQUEST_DATE] end,
  [PRINTER_ID] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PRINTER_ID] end,
  [USER_THEME] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [USER_THEME] end   where [USER_ID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[USER_ID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IDM_U_USER]', @param2=@primarykey_text   End
end 
end 
