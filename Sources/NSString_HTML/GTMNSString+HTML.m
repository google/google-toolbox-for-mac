//
//  GTMNSString+HTML.m
//  Dealing with NSStrings that contain HTML
//
//  Copyright 2006-2008 Google Inc.
//
//  Licensed under the Apache License, Version 2.0 (the "License"); you may not
//  use this file except in compliance with the License.  You may obtain a copy
//  of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
//  WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.  See the
//  License for the specific language governing permissions and limitations under
//  the License.
//

#include <dispatch/dispatch.h>
#include <limits.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#import "GTMDefines.h"
#import "GTMNSString+HTML.h"

typedef struct {
  NSString *escapeSequence;
  unichar uchar;
} HTMLEscapeMap;

// Taken from http://www.w3.org/TR/xhtml1/dtds.html#a_dtd_Special_characters
// Ordered by uchar lowest to highest for bsearching
static HTMLEscapeMap gAsciiHTMLEscapeMap[] = {
  // A.2.2. Special characters
  { @"&quot;", 34 },
  { @"&amp;", 38 },
  { @"&apos;", 39 },
  { @"&lt;", 60 },
  { @"&gt;", 62 },

    // A.2.1. Latin-1 characters
  { @"&nbsp;", 160 },
  { @"&iexcl;", 161 },
  { @"&cent;", 162 },
  { @"&pound;", 163 },
  { @"&curren;", 164 },
  { @"&yen;", 165 },
  { @"&brvbar;", 166 },
  { @"&sect;", 167 },
  { @"&uml;", 168 },
  { @"&copy;", 169 },
  { @"&ordf;", 170 },
  { @"&laquo;", 171 },
  { @"&not;", 172 },
  { @"&shy;", 173 },
  { @"&reg;", 174 },
  { @"&macr;", 175 },
  { @"&deg;", 176 },
  { @"&plusmn;", 177 },
  { @"&sup2;", 178 },
  { @"&sup3;", 179 },
  { @"&acute;", 180 },
  { @"&micro;", 181 },
  { @"&para;", 182 },
  { @"&middot;", 183 },
  { @"&cedil;", 184 },
  { @"&sup1;", 185 },
  { @"&ordm;", 186 },
  { @"&raquo;", 187 },
  { @"&frac14;", 188 },
  { @"&frac12;", 189 },
  { @"&frac34;", 190 },
  { @"&iquest;", 191 },
  { @"&Agrave;", 192 },
  { @"&Aacute;", 193 },
  { @"&Acirc;", 194 },
  { @"&Atilde;", 195 },
  { @"&Auml;", 196 },
  { @"&Aring;", 197 },
  { @"&AElig;", 198 },
  { @"&Ccedil;", 199 },
  { @"&Egrave;", 200 },
  { @"&Eacute;", 201 },
  { @"&Ecirc;", 202 },
  { @"&Euml;", 203 },
  { @"&Igrave;", 204 },
  { @"&Iacute;", 205 },
  { @"&Icirc;", 206 },
  { @"&Iuml;", 207 },
  { @"&ETH;", 208 },
  { @"&Ntilde;", 209 },
  { @"&Ograve;", 210 },
  { @"&Oacute;", 211 },
  { @"&Ocirc;", 212 },
  { @"&Otilde;", 213 },
  { @"&Ouml;", 214 },
  { @"&times;", 215 },
  { @"&Oslash;", 216 },
  { @"&Ugrave;", 217 },
  { @"&Uacute;", 218 },
  { @"&Ucirc;", 219 },
  { @"&Uuml;", 220 },
  { @"&Yacute;", 221 },
  { @"&THORN;", 222 },
  { @"&szlig;", 223 },
  { @"&agrave;", 224 },
  { @"&aacute;", 225 },
  { @"&acirc;", 226 },
  { @"&atilde;", 227 },
  { @"&auml;", 228 },
  { @"&aring;", 229 },
  { @"&aelig;", 230 },
  { @"&ccedil;", 231 },
  { @"&egrave;", 232 },
  { @"&eacute;", 233 },
  { @"&ecirc;", 234 },
  { @"&euml;", 235 },
  { @"&igrave;", 236 },
  { @"&iacute;", 237 },
  { @"&icirc;", 238 },
  { @"&iuml;", 239 },
  { @"&eth;", 240 },
  { @"&ntilde;", 241 },
  { @"&ograve;", 242 },
  { @"&oacute;", 243 },
  { @"&ocirc;", 244 },
  { @"&otilde;", 245 },
  { @"&ouml;", 246 },
  { @"&divide;", 247 },
  { @"&oslash;", 248 },
  { @"&ugrave;", 249 },
  { @"&uacute;", 250 },
  { @"&ucirc;", 251 },
  { @"&uuml;", 252 },
  { @"&yacute;", 253 },
  { @"&thorn;", 254 },
  { @"&yuml;", 255 },

  // A.2.2. Special characters cont'd
  { @"&OElig;", 338 },
  { @"&oelig;", 339 },
  { @"&Scaron;", 352 },
  { @"&scaron;", 353 },
  { @"&Yuml;", 376 },

  // A.2.3. Symbols
  { @"&fnof;", 402 },

  // A.2.2. Special characters cont'd
  { @"&circ;", 710 },
  { @"&tilde;", 732 },

  // A.2.3. Symbols cont'd
  { @"&Alpha;", 913 },
  { @"&Beta;", 914 },
  { @"&Gamma;", 915 },
  { @"&Delta;", 916 },
  { @"&Epsilon;", 917 },
  { @"&Zeta;", 918 },
  { @"&Eta;", 919 },
  { @"&Theta;", 920 },
  { @"&Iota;", 921 },
  { @"&Kappa;", 922 },
  { @"&Lambda;", 923 },
  { @"&Mu;", 924 },
  { @"&Nu;", 925 },
  { @"&Xi;", 926 },
  { @"&Omicron;", 927 },
  { @"&Pi;", 928 },
  { @"&Rho;", 929 },
  { @"&Sigma;", 931 },
  { @"&Tau;", 932 },
  { @"&Upsilon;", 933 },
  { @"&Phi;", 934 },
  { @"&Chi;", 935 },
  { @"&Psi;", 936 },
  { @"&Omega;", 937 },
  { @"&alpha;", 945 },
  { @"&beta;", 946 },
  { @"&gamma;", 947 },
  { @"&delta;", 948 },
  { @"&epsilon;", 949 },
  { @"&zeta;", 950 },
  { @"&eta;", 951 },
  { @"&theta;", 952 },
  { @"&iota;", 953 },
  { @"&kappa;", 954 },
  { @"&lambda;", 955 },
  { @"&mu;", 956 },
  { @"&nu;", 957 },
  { @"&xi;", 958 },
  { @"&omicron;", 959 },
  { @"&pi;", 960 },
  { @"&rho;", 961 },
  { @"&sigmaf;", 962 },
  { @"&sigma;", 963 },
  { @"&tau;", 964 },
  { @"&upsilon;", 965 },
  { @"&phi;", 966 },
  { @"&chi;", 967 },
  { @"&psi;", 968 },
  { @"&omega;", 969 },
  { @"&thetasym;", 977 },
  { @"&upsih;", 978 },
  { @"&piv;", 982 },

  // A.2.2. Special characters cont'd
  { @"&ensp;", 8194 },
  { @"&emsp;", 8195 },
  { @"&thinsp;", 8201 },
  { @"&zwnj;", 8204 },
  { @"&zwj;", 8205 },
  { @"&lrm;", 8206 },
  { @"&rlm;", 8207 },
  { @"&ndash;", 8211 },
  { @"&mdash;", 8212 },
  { @"&lsquo;", 8216 },
  { @"&rsquo;", 8217 },
  { @"&sbquo;", 8218 },
  { @"&ldquo;", 8220 },
  { @"&rdquo;", 8221 },
  { @"&bdquo;", 8222 },
  { @"&dagger;", 8224 },
  { @"&Dagger;", 8225 },
    // A.2.3. Symbols cont'd
  { @"&bull;", 8226 },
  { @"&hellip;", 8230 },

  // A.2.2. Special characters cont'd
  { @"&permil;", 8240 },

  // A.2.3. Symbols cont'd
  { @"&prime;", 8242 },
  { @"&Prime;", 8243 },

  // A.2.2. Special characters cont'd
  { @"&lsaquo;", 8249 },
  { @"&rsaquo;", 8250 },

  // A.2.3. Symbols cont'd
  { @"&oline;", 8254 },
  { @"&frasl;", 8260 },

  // A.2.2. Special characters cont'd
  { @"&euro;", 8364 },

  // A.2.3. Symbols cont'd
  { @"&image;", 8465 },
  { @"&weierp;", 8472 },
  { @"&real;", 8476 },
  { @"&trade;", 8482 },
  { @"&alefsym;", 8501 },
  { @"&larr;", 8592 },
  { @"&uarr;", 8593 },
  { @"&rarr;", 8594 },
  { @"&darr;", 8595 },
  { @"&harr;", 8596 },
  { @"&crarr;", 8629 },
  { @"&lArr;", 8656 },
  { @"&uArr;", 8657 },
  { @"&rArr;", 8658 },
  { @"&dArr;", 8659 },
  { @"&hArr;", 8660 },
  { @"&forall;", 8704 },
  { @"&part;", 8706 },
  { @"&exist;", 8707 },
  { @"&empty;", 8709 },
  { @"&nabla;", 8711 },
  { @"&isin;", 8712 },
  { @"&notin;", 8713 },
  { @"&ni;", 8715 },
  { @"&prod;", 8719 },
  { @"&sum;", 8721 },
  { @"&minus;", 8722 },
  { @"&lowast;", 8727 },
  { @"&radic;", 8730 },
  { @"&prop;", 8733 },
  { @"&infin;", 8734 },
  { @"&ang;", 8736 },
  { @"&and;", 8743 },
  { @"&or;", 8744 },
  { @"&cap;", 8745 },
  { @"&cup;", 8746 },
  { @"&int;", 8747 },
  { @"&there4;", 8756 },
  { @"&sim;", 8764 },
  { @"&cong;", 8773 },
  { @"&asymp;", 8776 },
  { @"&ne;", 8800 },
  { @"&equiv;", 8801 },
  { @"&le;", 8804 },
  { @"&ge;", 8805 },
  { @"&sub;", 8834 },
  { @"&sup;", 8835 },
  { @"&nsub;", 8836 },
  { @"&sube;", 8838 },
  { @"&supe;", 8839 },
  { @"&oplus;", 8853 },
  { @"&otimes;", 8855 },
  { @"&perp;", 8869 },
  { @"&sdot;", 8901 },
  { @"&lceil;", 8968 },
  { @"&rceil;", 8969 },
  { @"&lfloor;", 8970 },
  { @"&rfloor;", 8971 },
  { @"&lang;", 9001 },
  { @"&rang;", 9002 },
  { @"&loz;", 9674 },
  { @"&spades;", 9824 },
  { @"&clubs;", 9827 },
  { @"&hearts;", 9829 },
  { @"&diams;", 9830 }
};

// Taken from http://www.w3.org/TR/xhtml1/dtds.html#a_dtd_Special_characters
// This is table A.2.2 Special Characters
static HTMLEscapeMap gUnicodeHTMLEscapeMap[] = {
  // C0 Controls and Basic Latin
  { @"&quot;", 34 },
  { @"&amp;", 38 },
  { @"&apos;", 39 },
  { @"&lt;", 60 },
  { @"&gt;", 62 },

  // Latin Extended-A
  { @"&OElig;", 338 },
  { @"&oelig;", 339 },
  { @"&Scaron;", 352 },
  { @"&scaron;", 353 },
  { @"&Yuml;", 376 },

  // Spacing Modifier Letters
  { @"&circ;", 710 },
  { @"&tilde;", 732 },

  // General Punctuation
  { @"&ensp;", 8194 },
  { @"&emsp;", 8195 },
  { @"&thinsp;", 8201 },
  { @"&zwnj;", 8204 },
  { @"&zwj;", 8205 },
  { @"&lrm;", 8206 },
  { @"&rlm;", 8207 },
  { @"&ndash;", 8211 },
  { @"&mdash;", 8212 },
  { @"&lsquo;", 8216 },
  { @"&rsquo;", 8217 },
  { @"&sbquo;", 8218 },
  { @"&ldquo;", 8220 },
  { @"&rdquo;", 8221 },
  { @"&bdquo;", 8222 },
  { @"&dagger;", 8224 },
  { @"&Dagger;", 8225 },
  { @"&permil;", 8240 },
  { @"&lsaquo;", 8249 },
  { @"&rsaquo;", 8250 },
  { @"&euro;", 8364 },
};


// Utility function for Bsearching table above
static int EscapeMapCompare(const void *ucharVoid, const void *mapVoid) {
  const unichar *uchar = (const unichar*)ucharVoid;
  const HTMLEscapeMap *map = (const HTMLEscapeMap*)mapVoid;
  int val;
  if (*uchar > map->uchar) {
    val = 1;
  } else if (*uchar < map->uchar) {
    val = -1;
  } else {
    val = 0;
  }
  return val;
}

static NSString *StringByEscapingHTMLUsingTable(NSString *src,
                                                HTMLEscapeMap* table,
                                                NSUInteger tableSize,
                                                BOOL escapeUnicode) {
  NSUInteger length = [src length];
  if (!length) {
    return src;
  }

  NSMutableString *finalString = [NSMutableString string];
  NSMutableData *data2 = [NSMutableData dataWithCapacity:sizeof(unichar) * length];

  // this block is common between GTMNSString+HTML and GTMNSString+XML but
  // it's so short that it isn't really worth trying to share.
  const unichar *buffer = CFStringGetCharactersPtr((CFStringRef)src);
  if (!buffer) {
    // We want this buffer to be autoreleased.
    NSMutableData *data = [NSMutableData dataWithLength:length * sizeof(UniChar)];
    if (!data) {
      // COV_NF_START  - Memory fail case
      _GTMDevLog(@"couldn't alloc buffer");
      // If we can't get enough memory for the buffer copy, odds are finalString
      // will also run out of memory, so just give up.
      abort();
      // COV_NF_END
    }
    [src getCharacters:[data mutableBytes]];
    buffer = [data bytes];
  }

  if (!buffer || !data2) {
    // COV_NF_START
    _GTMDevLog(@"Unable to allocate buffer or data2");
    // If we can't get enough memory for the buffer copy, odds are finalString
    // will also run out of memory, so just give up.
    abort();
    // COV_NF_END
  }

  unichar *buffer2 = (unichar *)[data2 mutableBytes];

  NSUInteger buffer2Length = 0;

  for (NSUInteger i = 0; i < length; ++i) {
    HTMLEscapeMap *val = bsearch(&buffer[i], table,
                                 tableSize / sizeof(HTMLEscapeMap),
                                 sizeof(HTMLEscapeMap), EscapeMapCompare);
    if (val || (escapeUnicode && buffer[i] > 127)) {
      if (buffer2Length) {
        CFStringAppendCharacters((CFMutableStringRef)finalString,
                                 buffer2,
                                 buffer2Length);
        buffer2Length = 0;
      }
      if (val) {
        [finalString appendString:val->escapeSequence];
      }
      else {
        _GTMDevAssert(escapeUnicode && buffer[i] > 127, @"Illegal Character");
        [finalString appendFormat:@"&#%d;", buffer[i]];
      }
    } else {
      buffer2[buffer2Length] = buffer[i];
      buffer2Length += 1;
    }
  }
  if (buffer2Length) {
    CFStringAppendCharacters((CFMutableStringRef)finalString,
                             buffer2,
                             buffer2Length);
  }
  return finalString;
}

// Min/max lengths of valid HTML character references we decode:
//   min 4: "&lt;", "&#1;"
//   max 10: "&thetasym;", "&#x10FFFF;", "&#1114111;"
enum {
  kMinHTMLEntityLength = 4,
  kMaxHTMLEntityLength = 10,
  kUnescapeOutputBatchSize = 512,
};

typedef struct {
  char escapeSequence[kMaxHTMLEntityLength + 1];  // NUL-terminated pure ASCII.
  unichar uchar;
} HTMLNamedEscapeEntry;

static int NamedEscapeEntryCompare(const void *lhsVoid, const void *rhsVoid) {
  const HTMLNamedEscapeEntry *lhs = (const HTMLNamedEscapeEntry *)lhsVoid;
  const HTMLNamedEscapeEntry *rhs = (const HTMLNamedEscapeEntry *)rhsVoid;
  return strcmp(lhs->escapeSequence, rhs->escapeSequence);
}

// Lazily builds a copy of gAsciiHTMLEscapeMap sorted by escapeSequence for
// binary search during unescaping, keeping gAsciiHTMLEscapeMap as the single
// source of truth.
static const HTMLNamedEscapeEntry *SortedNamedEscapeTable(size_t *outCount) {
  enum { kCount = sizeof(gAsciiHTMLEscapeMap) / sizeof(HTMLEscapeMap) };
  static HTMLNamedEscapeEntry gSortedNamedEscapes[kCount];
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    for (size_t i = 0; i < kCount; ++i) {
      NSString *seq = gAsciiHTMLEscapeMap[i].escapeSequence;
      Boolean ok = CFStringGetCString((__bridge CFStringRef)seq,
                                      gSortedNamedEscapes[i].escapeSequence,
                                      sizeof(gSortedNamedEscapes[i].escapeSequence),
                                      kCFStringEncodingASCII);
      _GTMDevAssert(ok, @"Escape sequence must be <= %d ASCII chars: %@",
                    kMaxHTMLEntityLength, seq);
      GTM_UNUSED(ok);
#if !defined(NS_BLOCK_ASSERTIONS)
      size_t seqLen = strlen(gSortedNamedEscapes[i].escapeSequence);
      _GTMDevAssert(seqLen >= kMinHTMLEntityLength && seqLen <= kMaxHTMLEntityLength,
                    @"Escape sequence length %zu out of [%d, %d]: %@",
                    seqLen, kMinHTMLEntityLength, kMaxHTMLEntityLength, seq);
      _GTMDevAssert(gSortedNamedEscapes[i].escapeSequence[0] == '&' &&
                    gSortedNamedEscapes[i].escapeSequence[seqLen - 1] == ';',
                    @"Escape sequence must start with '&' and end with ';': %@", seq);
      if (i > 0) {
        _GTMDevAssert(gAsciiHTMLEscapeMap[i - 1].uchar < gAsciiHTMLEscapeMap[i].uchar,
                      @"gAsciiHTMLEscapeMap must be strictly sorted by uchar at index %zu", i);
      }
#endif
      gSortedNamedEscapes[i].uchar = gAsciiHTMLEscapeMap[i].uchar;
    }
    qsort(gSortedNamedEscapes, kCount, sizeof(HTMLNamedEscapeEntry), NamedEscapeEntryCompare);
#if !defined(NS_BLOCK_ASSERTIONS)
    for (size_t i = 1; i < kCount; ++i) {
      _GTMDevAssert(strcmp(gSortedNamedEscapes[i - 1].escapeSequence,
                           gSortedNamedEscapes[i].escapeSequence) < 0,
                    @"gSortedNamedEscapes must be strictly sorted/unique at index %zu: %s vs %s",
                    i,
                    gSortedNamedEscapes[i - 1].escapeSequence,
                    gSortedNamedEscapes[i].escapeSequence);
    }
#endif
  });
  *outCount = kCount;
  return gSortedNamedEscapes;
}

// Decodes a candidate HTML entity in |entity[0..length-1]| where
// entity[0] == '&', entity[length - 1] == ';', and
// kMinHTMLEntityLength <= length <= kMaxHTMLEntityLength.
// Returns YES and writes 1 or 2 UTF-16 code units to |outChars| on success.
static BOOL DecodeHTMLEntity(const unichar *entity,
                             NSUInteger length,
                             unichar outChars[2],
                             NSUInteger *outLength) {
  if (entity[1] == '#') {
    uint32_t value = 0;
    if (entity[2] == 'x' || entity[2] == 'X') {
      // Hex escape sequences: &#xa3; (at most 6 hex digits since length <= 10).
      if (length <= 4) {
        return NO;
      }
      for (NSUInteger i = 3; i < length - 1; ++i) {
        unichar c = entity[i];
        uint32_t digit;
        if (c >= '0' && c <= '9') {
          digit = (uint32_t)(c - '0');
        } else if (c >= 'a' && c <= 'f') {
          digit = (uint32_t)(c - 'a' + 10);
        } else if (c >= 'A' && c <= 'F') {
          digit = (uint32_t)(c - 'A' + 10);
        } else {
          return NO;
        }
        value = (value << 4) | digit;
      }
    } else {
      // Decimal escape sequences: &#123; (at most 7 decimal digits since length <= 10).
      for (NSUInteger i = 2; i < length - 1; ++i) {
        unichar c = entity[i];
        if (c < '0' || c > '9') {
          return NO;
        }
        value = value * 10 + (uint32_t)(c - '0');
      }
    }
    if (value == 0) {
      return NO;
    }
    if (value < USHRT_MAX) {
      outChars[0] = (unichar)value;
      *outLength = 1;
      return YES;
    } else if (value >= 0x10000 && value <= 0x10FFFF) {
      // Code points in Unicode supplementary planes.
      uint32_t subtractedValue = value - 0x10000;
      outChars[0] = (unichar)(0xD800 + (subtractedValue >> 10));
      outChars[1] = (unichar)(0xDC00 + (subtractedValue & 0x3FF));
      *outLength = 2;
      return YES;
    }
    return NO;
  }

  // Named character references (all entries in gAsciiHTMLEscapeMap are pure ASCII).
  char key[kMaxHTMLEntityLength + 1];
  for (NSUInteger i = 0; i < length; ++i) {
    if (entity[i] > 127) {
      return NO;
    }
    key[i] = (char)entity[i];
  }
  key[length] = '\0';

  size_t tableCount = 0;
  const HTMLNamedEscapeEntry *table = SortedNamedEscapeTable(&tableCount);
  size_t low = 0;
  size_t high = tableCount;
  while (low < high) {
    size_t mid = low + (high - low) / 2;
    int cmp = strcmp(key, table[mid].escapeSequence);
    if (cmp == 0) {
      outChars[0] = table[mid].uchar;
      *outLength = 1;
      return YES;
    } else if (cmp < 0) {
      high = mid;
    } else {
      low = mid + 1;
    }
  }
  return NO;
}

static void FlushUnescapeOutputBuffer(NSMutableString *dst,
                                      unichar *outBuf,
                                      NSUInteger *outCount) {
  if (*outCount > 0) {
    CFStringAppendCharacters((__bridge CFMutableStringRef)dst, outBuf, (CFIndex)*outCount);
    *outCount = 0;
  }
}

static void AppendSourceSliceToOutput(NSMutableString *dst,
                                      NSString *src,
                                      unichar *outBuf,
                                      NSUInteger *outCount,
                                      NSUInteger start,
                                      NSUInteger end) {
  NSUInteger remaining = end - start;
  if (remaining <= kUnescapeOutputBatchSize - *outCount) {
    CFStringGetCharacters((__bridge CFStringRef)src,
                          CFRangeMake((CFIndex)start, (CFIndex)remaining),
                          outBuf + *outCount);
    *outCount += remaining;
    return;
  }
  FlushUnescapeOutputBuffer(dst, outBuf, outCount);
  NSUInteger pos = start;
  while (pos < end) {
    NSUInteger chunkLen = end - pos;
    if (chunkLen >= kUnescapeOutputBatchSize) {
      CFStringGetCharacters((__bridge CFStringRef)src,
                            CFRangeMake((CFIndex)pos, (CFIndex)kUnescapeOutputBatchSize),
                            outBuf);
      CFStringAppendCharacters((__bridge CFMutableStringRef)dst,
                               outBuf,
                               (CFIndex)kUnescapeOutputBatchSize);
      pos += kUnescapeOutputBatchSize;
    } else {
      CFStringGetCharacters((__bridge CFStringRef)src,
                            CFRangeMake((CFIndex)pos, (CFIndex)chunkLen),
                            outBuf);
      *outCount = chunkLen;
      pos += chunkLen;
    }
  }
}

@implementation NSString (GTMNSStringHTMLAdditions)

- (NSString *)gtm_stringByEscapingForHTML {
  return StringByEscapingHTMLUsingTable(self,
                                        gUnicodeHTMLEscapeMap,
                                        sizeof(gUnicodeHTMLEscapeMap),
                                        /*escapingUnicode=*/NO);
} // gtm_stringByEscapingHTML

- (NSString *)gtm_stringByEscapingForAsciiHTML {
  return StringByEscapingHTMLUsingTable(self,
                                        gAsciiHTMLEscapeMap,
                                        sizeof(gAsciiHTMLEscapeMap),
                                        /*escapingUnicode=*/YES);
} // gtm_stringByEscapingAsciiHTML

- (NSString *)gtm_stringByUnescapingFromHTML {
  NSUInteger selfLength = [self length];
  NSRange firstAmp = [self rangeOfString:@"&"
                                 options:NSLiteralSearch
                                   range:NSMakeRange(0, selfLength)];
  // If no ampersands, we've got a quick way out.
  if (firstAmp.length == 0) {
    return self;
  }

  CFStringInlineBuffer inlineBuf;
  CFStringInitInlineBuffer((__bridge CFStringRef)self,
                           &inlineBuf,
                           CFRangeMake(0, (CFIndex)selfLength));

  NSMutableString *finalString = nil;
  unichar outBuf[kUnescapeOutputBatchSize];
  NSUInteger outCount = 0;
  NSUInteger runStart = 0;
  NSUInteger i = firstAmp.location;

  while (i < selfLength) {
    if (CFStringGetCharacterFromInlineBuffer(&inlineBuf, (CFIndex)i) != '&') {
      ++i;
      continue;
    }

    // Look ahead up to kMaxHTMLEntityLength chars for ';' (stopping early if
    // another '&' begins a new candidate sequence).
    NSUInteger maxEnd = (selfLength - i < kMaxHTMLEntityLength)
        ? selfLength
        : (i + kMaxHTMLEntityLength);
    unichar entityBuf[kMaxHTMLEntityLength];
    entityBuf[0] = '&';
    NSUInteger j = i + 1;
    BOOL foundSemi = NO;
    while (j < maxEnd) {
      unichar c = CFStringGetCharacterFromInlineBuffer(&inlineBuf, (CFIndex)j);
      if (c == '&') {
        break;
      }
      entityBuf[j - i] = c;
      if (c == ';') {
        foundSemi = YES;
        break;
      }
      ++j;
    }

    if (!foundSemi) {
      // Every character in (i, j) was checked and was neither '&' nor ';'.
      // Resume at j (which may be a new '&', maxEnd, or selfLength).
      i = j;
      continue;
    }

    NSUInteger entityLen = j - i + 1;
    unichar decoded[2];
    NSUInteger decodedLen = 0;
    if (entityLen >= kMinHTMLEntityLength &&
        DecodeHTMLEntity(entityBuf, entityLen, decoded, &decodedLen)) {
      if (!finalString) {
        finalString = [NSMutableString stringWithCapacity:selfLength];
      }
      if (i > runStart) {
        AppendSourceSliceToOutput(finalString, self, outBuf, &outCount, runStart, i);
      }
      if (outCount + decodedLen > kUnescapeOutputBatchSize) {
        FlushUnescapeOutputBuffer(finalString, outBuf, &outCount);
      }
      outBuf[outCount++] = decoded[0];
      if (decodedLen == 2) {
        outBuf[outCount++] = decoded[1];
      }
      runStart = j + 1;
    }
    i = j + 1;
  }

  if (!finalString) {
    return self;
  }
  if (runStart < selfLength) {
    AppendSourceSliceToOutput(finalString, self, outBuf, &outCount, runStart, selfLength);
  }
  FlushUnescapeOutputBuffer(finalString, outBuf, &outCount);
  return finalString;
} // gtm_stringByUnescapingFromHTML



@end
