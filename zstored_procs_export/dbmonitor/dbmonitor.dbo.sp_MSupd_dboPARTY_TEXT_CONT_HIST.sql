-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_TEXT_CONT_HIST

create procedure [sp_MSupd_dboPARTY_TEXT_CONT_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(90) = NULL,
  @c5 varchar(255) = NULL,
  @c6 varchar(12) = NULL,
  @c7 varchar(255) = NULL,
  @c8 varchar(25) = NULL,
  @c9 varchar(40) = NULL,
  @c10 varchar(10) = NULL,
  @c11 varchar(10) = NULL,
  @c12 varchar(10) = NULL,
  @c13 varchar(40) = NULL,
  @c14 varchar(30) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[PARTY_TEXT_CONT_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PURPOSE] end,
  [NAME] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [NAME] end,
  [ADDRESS] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ADDRESS] end,
  [PARTY_REF] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [PARTY_REF] end,
  [EMAIL_ID] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [EMAIL_ID] end,
  [PHONE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [PHONE] end,
  [DESIGNATION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [DESIGNATION] end,
  [P_ADDRESS_PURPOSE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [P_ADDRESS_PURPOSE] end,
  [P_EMAILID_PURPOSE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [P_EMAILID_PURPOSE] end,
  [P_PHONE_PURPOSE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [P_PHONE_PURPOSE] end,
  [DEPARTMENT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [DEPARTMENT] end,
  [REMARKS] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [REMARKS] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_TEXT_CONT_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_TEXT_CONT_HIST] set
  [NAME] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [NAME] end,
  [ADDRESS] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ADDRESS] end,
  [PARTY_REF] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [PARTY_REF] end,
  [EMAIL_ID] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [EMAIL_ID] end,
  [PHONE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [PHONE] end,
  [DESIGNATION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [DESIGNATION] end,
  [P_ADDRESS_PURPOSE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [P_ADDRESS_PURPOSE] end,
  [P_EMAILID_PURPOSE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [P_EMAILID_PURPOSE] end,
  [P_PHONE_PURPOSE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [P_PHONE_PURPOSE] end,
  [DEPARTMENT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [DEPARTMENT] end,
  [REMARKS] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [REMARKS] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_TEXT_CONT_HIST]', @param2=@primarykey_text   End
end 
end 
