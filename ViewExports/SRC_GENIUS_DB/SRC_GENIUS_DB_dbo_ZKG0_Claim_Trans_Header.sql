CREATE VIEW dbo.ZKG0_Claim_Trans_Header
AS
SELECT     G0FANO AS [Claim Master Code], G0FBCD AS [Claim Section Code], G0F3CD AS [Claim Trans Hdr Code], G0F3NG AS [ClTrHdr Narr Group Code], 
                      G0F3AC AS [ClTrHdr A/C Curr], G0F3OC AS [ClTrHdr Orig Curr], G0F3AR AS [Acc-Base Rate], G0F3AO AS [Acc-Base Rate Oprd], 
                      G0F3OA AS [Orig-Acc Rate], G0F3AA AS [Orig-Acc Rate Oprd], G0OBRT AS [Orig-Base Rate], G0OBXT AS [Orig-Base Rate Oprd], 
                      G0G0T0 AS [ClTrHdr Total(Orig Curr)], G0G0TA AS [ClTrHdr Total(Acc Curr)], G0G0TB AS [ClTrHdr Total(Base Curr)], 
                      G0G0RG AS [Rel Grs Claim Trans Hdr C], G0COCD AS [INCAS Company Code], G0LECD AS [INCAS Ledger Code], G0ACID AS [INCAS 3 Chr Account Code],
                       G0SBCD AS [INCAS Sub Account Code], G0SMTY AS [INCAS Statement Type], G0TRLC AS [INCAS Trans Ledger Code], 
                      G0TRRF AS [INCAS Transaction Ref], G0F3TD AS [ClTrHdr Transaction Date], G0F3RP AS [ClTrHdr Reporting Period], G0G0OR AS [Our Claim Trans Ref], 
                      G0G0TR AS [Their Claim Trans Ref], G0G0TD AS [Claim Trans Description], G0F3PD AS [Posting Date], G0G0F1 AS [GGN Claim Trn Hdr Flag 1], 
                      G0G0F2 AS [GGN Claim Trn Hdr Flag 2], G0G0F3 AS [ClTrnHdr RI Level], G0G0F4 AS [Document Despatch Flag], G0E0CD AS [GGN Stats Header Seq], 
                      G0E2CD AS [GGN Stats Section Seq], G0G0PT AS [Claim Payment Type], G0G0PD AS [Payment Date], G0G0CQ AS [Cheque Number], 
                      G0G0PY AS [Payee Name Code], G0G0PQ AS [Payee Name Inv Seq], G0G0NP AS [Payee Name], G0G0AN AS [Addressee Name Code], 
                      G0G0NI AS [Addressee Name Involvemen], G0ADCD AS [Address Code], G0BICD AS [BANK ACCOUNT CODE], G0OGCU AS [Currency of Amounts], 
                      G0G0B1 AS [GGN Claim Bank Trn Ref 1], G0G0B2 AS [GGN Claim Bank Trn Ref 2], G0G0BD AS [GGN Claim Bank Trn Desc.], 
                      G0G0C1 AS [GGN Claim Cash Trn Ref 1], G0G0C2 AS [GGN Claim Cash Trn Ref 2], G0G0CD AS [GGN Claim Cash Trn Desc.], 
                      G0T8ID AS [GENIUS User ID], G0JBNM AS [Job Name], G0WDJM AS [Job Number], G0DJD1 AS [Entry Date], G0DJQ1 AS [Entry Time], 
                      G0CTHA AS [ClTrHdr Authorisation Sts], G0F3MN AS [ClTrHdr RI Mstr No], G0F3MS AS [ClTrHdr RI Mstr Seq], G0F3SS AS [ClTrHdr RI Sct Seq], 
                      G0G0RI AS [ClTrHdr RI Att Seq], G0G0PN AS [Payment Batch Number], G0G0RP AS [Rollup Flag], G0G0RM AS [Rollup Claim Master Code], 
                      G0G0RS AS [Rollup Claim Section Code], G0G0RU AS [Rollup Claim Trans Header], G0G0P1 AS [Claim Trans Hdr Type], G0G0P2 AS [O/S Status], 
                      G0MANU AS [Master Number], G0MASE AS [Master Sequence], G0RKRS AS [Section Sequence], G0G0MN AS [2nd RI Master Number], 
                      G0G0MS AS [2nd RI Master Sequence], G0G0SS AS [2nd RI Section Sequence], G0RIAQ AS [RI Attachment Sequence], G0G0RL AS [RI Level Indicator], 
                      G0G0FD AS [Claim Paid Date From], G0G0DT AS [Claim Paid Date To], G0G0A1 AS [Clm Trn Hdr Amount 1], G0G0A2 AS [Clm Trn Hdr Amount 2], 
                      G0G0XR AS [Clm Trn Hdr Exchange Rate], G0G0XO AS [Clm Trn Hdr X-Rate Operd], G0G0D1 AS [Clm Trn Hdr Date 1], G0G0D2 AS [Clm Trn Hdr Date 2], 
                      G0G0G1 AS [Clm Trn Hdr Flag 1], G0G0G2 AS [Clm Trn Hdr Flag 2], G0G0G3 AS [Clm Trn Hdr Flag 3], G0G0G4 AS [Clm Trn Hdr Flag 4], 
                      G0G0G5 AS [Clm Trn Hdr Flag 5], G0G0G6 AS [Clm Trn Hdr Flag 6], G0G0G7 AS [Clm Trn Hdr Flag 7], G0G0G8 AS [Clm Trn Hdr Flag 8], 
                      G0G0G9 AS [Clm Trn Hdr Flag 9], G0G0G0 AS [Clm Trn Hdr Flag 10]
FROM         dbo.ZKG0DF00_ClaimTransHeader_WHS ZKG0DF00_ClaimTransHeader_WHS_1

