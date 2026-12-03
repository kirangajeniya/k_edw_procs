-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_HIST

create procedure [sp_MSins_dboPARTY_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 char(1),
    @c4 varchar(2),
    @c5 varchar(255),
    @c6 char(1),
    @c7 char(1),
    @c8 varchar(12),
    @c9 varchar(16),
    @c10 varchar(16),
    @c11 varchar(16),
    @c12 varchar(30),
    @c13 varchar(15),
    @c14 varchar(90),
    @c15 varchar(90),
    @c16 varchar(90),
    @c17 varchar(90),
    @c18 varchar(90),
    @c19 varchar(90),
    @c20 varchar(90),
    @c21 varchar(90),
    @c22 varchar(90),
    @c23 varchar(90),
    @c24 varchar(90),
    @c25 varchar(90),
    @c26 varchar(90),
    @c27 varchar(90),
    @c28 varchar(90),
    @c29 varchar(90),
    @c30 varchar(90),
    @c31 varchar(90),
    @c32 varchar(90),
    @c33 varchar(90),
    @c34 varchar(90),
    @c35 varchar(90),
    @c36 datetime2(0),
    @c37 datetime2(0),
    @c38 varchar(1),
    @c39 varchar(3),
    @c40 varchar(3)
as
begin  
 insert into [FGEN_SG].[PARTY_HIST] (
  [PARTYID],
  [SCN],
  [PREF_ADDRESS_PURPOSE],
  [PREF_PHONE_PURPOSE],
  [REFERRAL_INFO],
  [SEND_MAILER],
  [BAD_NAMES],
  [REP_PARENT],
  [CAMPAIGN],
  [PREF_CURRENCY],
  [STATUS],
  [UPDATED_BY],
  [GST_REG_NO],
  [FREETEXT1],
  [FREETEXT2],
  [FREETEXT3],
  [FREETEXT4],
  [FREETEXT5],
  [FREETEXT6],
  [FREETEXT7],
  [FREETEXT8],
  [FREETEXT9],
  [FREETEXT10],
  [FREETEXT11],
  [FREETEXT12],
  [FREETEXT13],
  [FREETEXT14],
  [FREETEXT15],
  [FREETEXT16],
  [FREETEXT17],
  [FREETEXT18],
  [FREETEXT19],
  [FREETEXT20],
  [FREETEXT21],
  [FREETEXT22],
  [UPDATED_DATE],
  [GST_REG_DATE],
  [COMM_STATUS],
  [COMM_BOOKING_ON],
  [COMM_LEVEL]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8,
  @c9,
  @c10,
  @c11,
  @c12,
  @c13,
  @c14,
  @c15,
  @c16,
  @c17,
  @c18,
  @c19,
  @c20,
  @c21,
  @c22,
  @c23,
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40 ) 
end  
