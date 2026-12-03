-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_HIST

create procedure [sp_MSupd_dboPARTY_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 char(1) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(255) = NULL,
  @c6 char(1) = NULL,
  @c7 char(1) = NULL,
  @c8 varchar(12) = NULL,
  @c9 varchar(16) = NULL,
  @c10 varchar(16) = NULL,
  @c11 varchar(16) = NULL,
  @c12 varchar(30) = NULL,
  @c13 varchar(15) = NULL,
  @c14 varchar(90) = NULL,
  @c15 varchar(90) = NULL,
  @c16 varchar(90) = NULL,
  @c17 varchar(90) = NULL,
  @c18 varchar(90) = NULL,
  @c19 varchar(90) = NULL,
  @c20 varchar(90) = NULL,
  @c21 varchar(90) = NULL,
  @c22 varchar(90) = NULL,
  @c23 varchar(90) = NULL,
  @c24 varchar(90) = NULL,
  @c25 varchar(90) = NULL,
  @c26 varchar(90) = NULL,
  @c27 varchar(90) = NULL,
  @c28 varchar(90) = NULL,
  @c29 varchar(90) = NULL,
  @c30 varchar(90) = NULL,
  @c31 varchar(90) = NULL,
  @c32 varchar(90) = NULL,
  @c33 varchar(90) = NULL,
  @c34 varchar(90) = NULL,
  @c35 varchar(90) = NULL,
  @c36 datetime2(0) = NULL,
  @c37 datetime2(0) = NULL,
  @c38 varchar(1) = NULL,
  @c39 varchar(3) = NULL,
  @c40 varchar(3) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PREF_ADDRESS_PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PREF_ADDRESS_PURPOSE] end,
  [PREF_PHONE_PURPOSE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [PREF_PHONE_PURPOSE] end,
  [REFERRAL_INFO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [REFERRAL_INFO] end,
  [SEND_MAILER] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [SEND_MAILER] end,
  [BAD_NAMES] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [BAD_NAMES] end,
  [REP_PARENT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [REP_PARENT] end,
  [CAMPAIGN] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CAMPAIGN] end,
  [PREF_CURRENCY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [PREF_CURRENCY] end,
  [STATUS] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [STATUS] end,
  [UPDATED_BY] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [UPDATED_BY] end,
  [GST_REG_NO] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [GST_REG_NO] end,
  [FREETEXT1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [FREETEXT1] end,
  [FREETEXT2] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [FREETEXT2] end,
  [FREETEXT3] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [FREETEXT3] end,
  [FREETEXT4] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [FREETEXT4] end,
  [FREETEXT5] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [FREETEXT5] end,
  [FREETEXT6] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [FREETEXT6] end,
  [FREETEXT7] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [FREETEXT7] end,
  [FREETEXT8] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [FREETEXT8] end,
  [FREETEXT9] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [FREETEXT9] end,
  [FREETEXT10] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [FREETEXT10] end,
  [FREETEXT11] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [FREETEXT11] end,
  [FREETEXT12] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [FREETEXT12] end,
  [FREETEXT13] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [FREETEXT13] end,
  [FREETEXT14] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [FREETEXT14] end,
  [FREETEXT15] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [FREETEXT15] end,
  [FREETEXT16] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [FREETEXT16] end,
  [FREETEXT17] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [FREETEXT17] end,
  [FREETEXT18] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [FREETEXT18] end,
  [FREETEXT19] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [FREETEXT19] end,
  [FREETEXT20] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [FREETEXT20] end,
  [FREETEXT21] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [FREETEXT21] end,
  [FREETEXT22] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [FREETEXT22] end,
  [UPDATED_DATE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [UPDATED_DATE] end,
  [GST_REG_DATE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [GST_REG_DATE] end,
  [COMM_STATUS] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [COMM_STATUS] end,
  [COMM_BOOKING_ON] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [COMM_BOOKING_ON] end,
  [COMM_LEVEL] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [COMM_LEVEL] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_HIST] set
  [PREF_ADDRESS_PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PREF_ADDRESS_PURPOSE] end,
  [PREF_PHONE_PURPOSE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [PREF_PHONE_PURPOSE] end,
  [REFERRAL_INFO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [REFERRAL_INFO] end,
  [SEND_MAILER] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [SEND_MAILER] end,
  [BAD_NAMES] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [BAD_NAMES] end,
  [REP_PARENT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [REP_PARENT] end,
  [CAMPAIGN] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CAMPAIGN] end,
  [PREF_CURRENCY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [PREF_CURRENCY] end,
  [STATUS] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [STATUS] end,
  [UPDATED_BY] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [UPDATED_BY] end,
  [GST_REG_NO] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [GST_REG_NO] end,
  [FREETEXT1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [FREETEXT1] end,
  [FREETEXT2] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [FREETEXT2] end,
  [FREETEXT3] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [FREETEXT3] end,
  [FREETEXT4] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [FREETEXT4] end,
  [FREETEXT5] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [FREETEXT5] end,
  [FREETEXT6] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [FREETEXT6] end,
  [FREETEXT7] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [FREETEXT7] end,
  [FREETEXT8] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [FREETEXT8] end,
  [FREETEXT9] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [FREETEXT9] end,
  [FREETEXT10] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [FREETEXT10] end,
  [FREETEXT11] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [FREETEXT11] end,
  [FREETEXT12] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [FREETEXT12] end,
  [FREETEXT13] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [FREETEXT13] end,
  [FREETEXT14] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [FREETEXT14] end,
  [FREETEXT15] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [FREETEXT15] end,
  [FREETEXT16] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [FREETEXT16] end,
  [FREETEXT17] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [FREETEXT17] end,
  [FREETEXT18] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [FREETEXT18] end,
  [FREETEXT19] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [FREETEXT19] end,
  [FREETEXT20] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [FREETEXT20] end,
  [FREETEXT21] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [FREETEXT21] end,
  [FREETEXT22] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [FREETEXT22] end,
  [UPDATED_DATE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [UPDATED_DATE] end,
  [GST_REG_DATE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [GST_REG_DATE] end,
  [COMM_STATUS] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [COMM_STATUS] end,
  [COMM_BOOKING_ON] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [COMM_BOOKING_ON] end,
  [COMM_LEVEL] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [COMM_LEVEL] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_HIST]', @param2=@primarykey_text   End
end 
end 
