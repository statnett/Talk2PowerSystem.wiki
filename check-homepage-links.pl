#!perl -w

# find links on homepage
open(HOME,"Home.mediawiki");
my %links;
while (<HOME>) {
  while (m{\[\[(.*?)\]\]}g) {
    my $link = $1;
    $link =~ s{-}{ }; # replace dash with space
    $links{$link} = 1;
    print "have [[$link]]\n"
  }
};

# Check all files
map {
  s{\..*$}{}; # remove extension
  s{-}{ }g; # replace dash with space
  print "[[$_]]\n" unless
    m{^(Home|check homepage links|Makefile|img)$} # The homepage doesn't need a link to itself
    || $links{$_}
} glob("*");
